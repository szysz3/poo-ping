#include <SPI.h>
#include <LoRa.h>
#include <LowPower.h>
#include <avr/power.h>
#include <avr/wdt.h>

#define RFM95_CS   8
#define RFM95_RST  4
#define RFM95_INT  7
#define VBAT_PIN   A9
#define SENSOR_PWR 5
#define STATUS_LED 13

// Unique tank identifier matching a key in backend/tanks.json (e.g. "septic", "rainwater")
#define NODE_ID "septic"

// Set DEV_MODE to 1 for bench/tripod development (115200 USB Serial monitor + LoRa TX every 5s, USB stays active).
// Set DEV_MODE to 0 for final battery deployment (3-hour deep sleep, full USB/PLL/bandgap shutdown, ~105-155uA sleep).
// IMPORTANT: Always attach an 868 MHz antenna (82mm wire in ANT hole or U.FL + ANT0004) before powering up!
#define DEV_MODE 0

// 1350 * 8s = 10800s (3 hours) when DEV_MODE == 0.
const int SLEEP_CYCLES = 1350;
// Loop delay (ms) between measurements when DEV_MODE == 1.
const unsigned long DEV_INTERVAL_MS = 5000;

// Optional calibration offset (in deg C) for the ATmega32u4 built-in silicon temperature sensor
const int TEMP_OFFSET_C = 7;

// Minimum physically plausible distance from sensor eyes to liquid surface (mm).
// With sensor lowered ~90 cm on the PVC drop tripod (100% full = ~220 mm below eyes), echoes < 120 mm indicate
// condensation droplets or spiderwebs directly on the ultrasonic eyes (rejected as close_fouling instead of 100% FULL).
const int MIN_VALID_DIST_MM = 120;
// Maximum acceptable spread (max - min, mm) across a 5-sample burst before flagging noisy acoustics
const int MAX_SPREAD_MM = 80;

// 868.125 MHz LoRa frequency (matches firmware/pooping_gateway/pooping_gateway.ino)
const long LORA_FREQ_HZ = 868125E3;
// 14 dBm (~65-85 mA peak total on PA_BOOST) reduces winter Li-Po voltage sag vs 17-20 dBm (~100-130 mA)
// while keeping >55 dB link margin (verified -71 dBm RSSI on PVC tripod).
// Raise back to 17 only if in-situ RSSI drops below -105 dBm.
const int LORA_TX_POWER_DBM = 14;

#if !DEV_MODE
void shutdownUsbHardware() {
#if defined(USBCON)
  USBDevice.detach();
  UDCON |= (1 << DETACH);                                   // Disconnect USB D+/D- pull-up cleanly
  UDIEN = 0;                                                // Clear USB device interrupt enables
  USBINT = 0;                                               // Clear pending VBUS interrupt flags
  USBCON |= (1 << FRZCLK);                                  // Freeze 48 MHz USB clock
  PLLCSR &= ~(1 << PLLE);                                   // Turn off 48 MHz USB PLL (~1 mA saving)
  PLLFRQ = 0;                                               // Clear PLL postscaler / USB clock divider
  USBCON &= ~((1 << USBE) | (1 << OTGPADE) | (1 << VBUSTE));// Disable USB controller + OTG/VBUS pads
  UHWCON &= ~(1 << UVREGE);                                 // Turn off internal USB pad regulator (~200-400 uA)
  power_usb_disable();                                      // Gate USB peripheral clock in PRR1
#endif
}
#endif

void configureLowPowerSilicon() {
  // 1. Permanently disable on-chip Analog Comparator and its bandgap select (~70 uA saving in sleep)
  ACSR = (1 << ACD);

  // 2. Disable digital input Schmitt triggers on analog pins — critically ADC12 (A9 / VBAT),
  //    which sits permanently at mid-rail (~1.9V) and would otherwise leak CMOS shoot-through current!
  DIDR0 = 0xFF; // A0..A5
  DIDR2 |= (1 << ADC12D) | (1 << ADC13D) | (1 << ADC10D) | (1 << ADC9D);

  // 3. Pull up truly unused digital GPIOs so floating pins never oscillate in humid air
  //    (Never pull up D0/D1 UART, D9/A9 VBAT divider, D5 SENSOR_PWR, or RFM95 SPI/CS/RST/INT pins!)
  const uint8_t unusedPins[] = {2, 3, 6, 10, 11, 12, 30};
  for (uint8_t i = 0; i < sizeof(unusedPins); i++) {
    pinMode(unusedPins[i], INPUT_PULLUP);
  }

  // 4. Gate permanently unused AVR peripheral clocks (Timer0 stays ON for millis()/delay() while awake)
  power_twi_disable();
  power_timer1_disable();
  power_timer3_disable();
  PRR1 |= (1 << 4); // Timer4 (PRTIM4 bit 4, not defined in older iom32u4.h)
  power_usart1_disable();
}

void enterDeepSleep(int cycles, bool sleepRadio = true) {
  if (sleepRadio) {
    LoRa.sleep();
  }

  // Clamp RX1 (D0) to LOW only after SEN0311 is unpowered so the 1.5 m UTP lead cannot float in sleep
  // while guaranteeing zero phantom-powering (D0 = 0V = GND).
  pinMode(0, OUTPUT);
  digitalWrite(0, LOW);

  // ATmega32u4 datasheet: disable SPI (clear SPE) BEFORE setting PRSPI, and pull up MISO (tri-stated by SX1276 in sleep)
  uint8_t savedSpcr = SPCR;
  SPCR &= ~(1 << SPE);
  power_spi_disable();
  pinMode(MISO, INPUT_PULLUP);

  power_usart1_disable();
  ADCSRA &= ~(1 << ADEN);
  power_adc_disable();

  // Pass ADC_ON because we already disabled ADEN & PRADC above: prevents LowPower from writing
  // ADCSRA |= (1 << ADEN) while PRADC=1 on every 8-second wakeup tick!
  for (int i = 0; i < cycles; i++) {
    LowPower.powerDown(SLEEP_8S, ADC_ON, BOD_OFF);
  }

  power_adc_enable();
  ADCSRA |= (1 << ADEN);
  pinMode(MISO, INPUT);
  power_spi_enable();
  SPCR = savedSpcr;
}

void setup() {
  // Clear any prior Watchdog reset flag immediately so AVR never enters a 16ms WDT boot loop
  MCUSR = 0;
  wdt_disable();

  pinMode(SENSOR_PWR, OUTPUT);
  digitalWrite(SENSOR_PWR, LOW);

  pinMode(STATUS_LED, OUTPUT);
  digitalWrite(STATUS_LED, HIGH);

  pinMode(0, INPUT);
  pinMode(1, OUTPUT);
  digitalWrite(1, LOW); // TX1 is unused; hold LOW so it never floats or phantom-powers anything
  pinMode(VBAT_PIN, INPUT);

  configureLowPowerSilicon();

#if DEV_MODE
  Serial.begin(115200);
  unsigned long serialWait = millis();
  while (!Serial && millis() - serialWait < 3000) {
    delay(10);
  }
  Serial.println(F("\n=== PooPing Node (DEV_MODE=1, 5s interval) ==="));
  digitalWrite(STATUS_LED, LOW);
#else
  // 5-second startup window (LED solid ON) before USB shutdown so new firmware can be uploaded easily after reset
  delay(5000);
  digitalWrite(STATUS_LED, LOW);
#endif

  LoRa.setPins(RFM95_CS, RFM95_RST, RFM95_INT);
  while (!LoRa.begin(LORA_FREQ_HZ)) {
#if DEV_MODE
    Serial.println(F("[ERROR] RFM95 LoRa init FAILED! Retrying in 3s... Check board selection (Adafruit Feather 32u4)."));
    for (int i = 0; i < 5; i++) {
      digitalWrite(STATUS_LED, HIGH);
      delay(100);
      digitalWrite(STATUS_LED, LOW);
      delay(100);
    }
    delay(3000);
#else
    // Avoid draining the battery in an 8s LED-blink loop and recover automatically if cold weather caused a transient glitch:
    // blink once on failure, shut down USB, sleep ~15 minutes (112 * 8s) in full deep sleep, then retry LoRa.begin().
    shutdownUsbHardware();
    for (int i = 0; i < 3; i++) {
      digitalWrite(STATUS_LED, HIGH);
      delay(80);
      digitalWrite(STATUS_LED, LOW);
      delay(80);
    }
    enterDeepSleep(112, false);
#endif
  }

  LoRa.setSpreadingFactor(9);
  LoRa.setSignalBandwidth(125E3);
  LoRa.setCodingRate4(5);
  LoRa.setSyncWord(0x12);
  LoRa.setTxPower(LORA_TX_POWER_DBM);
  LoRa.enableCrc();
  LoRa.sleep();

  // Two short blinks confirm LoRa radio initialized OK
  for (int i = 0; i < 2; i++) {
    digitalWrite(STATUS_LED, HIGH);
    delay(80);
    digitalWrite(STATUS_LED, LOW);
    delay(80);
  }

#if DEV_MODE
  Serial.print(F("[OK] RFM95 initialized: 868.125 MHz, SF9, BW 125 kHz, CR 4/5, SyncWord 0x12, "));
  Serial.print(LORA_TX_POWER_DBM);
  Serial.println(F(" dBm"));
#else
  shutdownUsbHardware();
#endif
}

int sampleBurst(int &distOut, int &spreadOut, uint8_t &qualityOut) {
  while (Serial1.available() > 0) {
    Serial1.read();
  }

  unsigned long start = millis();
  int validReadings[5];
  int count = 0;
  uint8_t frame[4] = {0, 0, 0, 0};
  uint8_t filled = 0;

  // 3000ms timeout collects up to 5 SEN0311 processed frames (~300ms/frame) for median + spread validation.
  // Sliding 4-byte window prevents losing a frame when a payload byte happens to equal 0xFF (e.g. 511/767/1023/1279/1535mm).
  while (millis() - start < 3000 && count < 5) {
    if (Serial1.available() > 0) {
      uint8_t b = (uint8_t)Serial1.read();
      if (filled < 4) {
        frame[filled++] = b;
      } else {
        frame[0] = frame[1];
        frame[1] = frame[2];
        frame[2] = frame[3];
        frame[3] = b;
      }
      if (filled == 4 && frame[0] == 0xFF && (((0xFF + frame[1] + frame[2]) & 0xFF) == frame[3])) {
        int dist = ((int)frame[1] << 8) | frame[2];
        if (dist >= 30 && dist < 4500) {
          validReadings[count++] = dist;
        }
        filled = 0;
      }
    }
  }

  if (count == 0) {
    distOut = -1;
    spreadOut = -1;
    qualityOut = 3; // timeout / blinded
    return 0;
  }

  // Sort samples ascending for median & min/max spread calculation
  for (int i = 0; i < count - 1; i++) {
    for (int j = i + 1; j < count; j++) {
      if (validReadings[j] < validReadings[i]) {
        int tmp = validReadings[i];
        validReadings[i] = validReadings[j];
        validReadings[j] = tmp;
      }
    }
  }

  int median = (count % 2 == 1)
                   ? validReadings[count / 2]
                   : (validReadings[count / 2 - 1] + validReadings[count / 2]) / 2;
  spreadOut = validReadings[count - 1] - validReadings[0];

  if (median < MIN_VALID_DIST_MM) {
    distOut = -2;   // close-range droplet or spiderweb fouling on eyes
    qualityOut = 2;
  } else if (spreadOut > MAX_SPREAD_MM) {
    distOut = median;
    qualityOut = 1; // noisy acoustic spread
  } else {
    distOut = median;
    qualityOut = 0; // clean stable reading
  }

  return count;
}

void readDistance(int &distMM, int &spreadMM, uint8_t &quality) {
  // Release D0 to high-Z INPUT before powering SEN0311 so there is never bus contention on SEN0311 TX
  pinMode(0, INPUT);
  digitalWrite(SENSOR_PWR, HIGH);
  delay(500);

  power_usart1_enable();
  Serial1.begin(9600);

  int count = sampleBurst(distMM, spreadMM, quality);

  // On any anomaly or sparse burst, wait 400ms (continuous 40kHz pulse warm-up) and retry once
  if (quality != 0 || count < 3) {
    delay(400);
    int retryDist, retrySpread;
    uint8_t retryQuality;
    int retryCount = sampleBurst(retryDist, retrySpread, retryQuality);

    bool retryBetter = (retryQuality < quality) ||
                       (retryQuality == quality && retryQuality <= 1 && retryCount >= count &&
                        (retrySpread < spreadMM || retryCount > count));
    if (retryBetter) {
      distMM = retryDist;
      spreadMM = retrySpread;
      quality = retryQuality;
    }
  }

  // Prevent phantom powering of SEN0311 through AVR UART ESD diodes & gate USART1 clock
  // (D0 stays INPUT here while SEN0311 powers down; enterDeepSleep() clamps D0 LOW once discharged)
  Serial1.end();
  power_usart1_disable();
  pinMode(0, INPUT);
  pinMode(1, OUTPUT);
  digitalWrite(1, LOW);
  digitalWrite(SENSOR_PWR, LOW);
}

float readBatteryVoltage() {
  // Ensure default 3.3V AVCC reference and MUX5 cleared before reading A9.
  // Note: measured BEFORE readDistance() for true resting OCV. Below ~3.50V in cold weather,
  // AP2112K-3.3 approaches dropout so readings plateau near ~3.45V; the <=15% (~3.68V) alert fires well above this.
  ADCSRB &= ~(1 << MUX5);
  ADMUX = (1 << REFS0);
  analogReference(DEFAULT);
  // Dummy read + delay charges the ADC sample-and-hold capacitor across the 100k/100k divider after sleep
  analogRead(VBAT_PIN);
  delay(5);
  float measuredvbat = analogRead(VBAT_PIN);
  measuredvbat *= 2.0;
  measuredvbat *= 3.3;
  measuredvbat /= 1024.0;
  return measuredvbat;
}

int readInternalTempC() {
  // ATmega32u4 on-chip temperature sensor: 2.56V internal reference + MUX5..0 = 100111
  ADMUX = (1 << REFS1) | (1 << REFS0) | 0x07;
  ADCSRB |= (1 << MUX5);
  delay(5); // Allow 2.56V bandgap reference to settle

  // Dummy conversion to settle ADC after reference switch
  ADCSRA |= (1 << ADSC);
  while (ADCSRA & (1 << ADSC));

  // Actual temperature conversion (~1 LSB/deg K, 273 LSB at 0 deg C)
  ADCSRA |= (1 << ADSC);
  while (ADCSRA & (1 << ADSC));
  int raw = ADCW;

  // CRITICAL: Immediately write ADMUX directly (analogReference() alone doesn't update ADMUX until next analogRead!)
  // so the 2.56V internal bandgap reference shuts off completely before 3-hour deep sleep (~80 uA saving!)
  ADCSRB &= ~(1 << MUX5);
  ADMUX = (1 << REFS0);
  analogReference(DEFAULT);

  return (raw - 273) + TEMP_OFFSET_C;
}

void loop() {
  // Measure resting battery OCV and ambient die temperature FIRST (before 2-7s ultrasonic load & MCU self-heating)
  float vbat = readBatteryVoltage();
  int tempC = readInternalTempC();

  int distMM = -1;
  int spreadMM = -1;
  uint8_t quality = 3;
  readDistance(distMM, spreadMM, quality);

#if DEV_MODE
  digitalWrite(STATUS_LED, HIGH);
#endif

  // 8-second hardware Watchdog guard around blocking LoRa TX: if an RFM95/SPI glitch ever
  // occurred in deep winter cold, MCU auto-resets instead of hanging awake during TX!
  wdt_enable(WDTO_8S);
  LoRa.idle();
  LoRa.beginPacket();
  LoRa.print("{\"id\":\"");
  LoRa.print(NODE_ID);
  LoRa.print("\",\"d\":");
  LoRa.print(distMM);
  LoRa.print(",\"v\":");
  LoRa.print(vbat, 2);
  LoRa.print(",\"t\":");
  LoRa.print(tempC);
  LoRa.print(",\"s\":");
  LoRa.print(spreadMM);
  LoRa.print(",\"q\":");
  LoRa.print(quality);
  LoRa.print("}");
  LoRa.endPacket();
  wdt_disable();

#if DEV_MODE
  LoRa.sleep();
  digitalWrite(STATUS_LED, LOW);

  Serial.print(F("TX -> {\"id\":\""));
  Serial.print(F(NODE_ID));
  Serial.print(F("\",\"d\":"));
  Serial.print(distMM);
  Serial.print(F(",\"v\":"));
  Serial.print(vbat, 2);
  Serial.print(F(",\"t\":"));
  Serial.print(tempC);
  Serial.print(F(",\"s\":"));
  Serial.print(spreadMM);
  Serial.print(F(",\"q\":"));
  Serial.print(quality);
  Serial.print(F("}  ("));
  if (quality == 0) Serial.print(F("OK"));
  else if (quality == 1) Serial.print(F("NOISY_SPREAD"));
  else if (quality == 2) {
    Serial.print(F("CLOSE_FOULING_<"));
    Serial.print(MIN_VALID_DIST_MM);
    Serial.print(F("mm"));
  } else Serial.print(F("SENSOR_TIMEOUT"));
  Serial.println(F(")"));

  delay(DEV_INTERVAL_MS);
#else
  enterDeepSleep(SLEEP_CYCLES);
#endif
}
