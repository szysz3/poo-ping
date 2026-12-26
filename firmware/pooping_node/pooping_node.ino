#include <SPI.h>
#include <LoRa.h>
#include <LowPower.h>
#include <avr/power.h>
#include <avr/sleep.h>
#include <avr/wdt.h>

#define RFM95_CS   8
#define RFM95_RST  4
#define RFM95_INT  7
#define VBAT_PIN   A9
#define SENSOR_PWR 5
#define STATUS_LED 13

// Unique tank identifier matching a key in backend/tanks.json (e.g. "septic", "rainwater")
#define NODE_ID "septic"

// Set DEV_MODE to 1 for bench/tripod development (115200 USB Serial monitor + LoRa TX every ~7s, USB stays active).
// Set DEV_MODE to 0 for final battery deployment (adaptive 8h/4h/2h deep sleep, full USB/PLL/bandgap/ADC shutdown).
// IMPORTANT: Always attach an 868 MHz antenna (82mm wire in ANT hole or U.FL + ANT0004) before powering up!
#define DEV_MODE 0

// Adaptive WDT deep-sleep schedule (each SLEEP_8S tick is ~8s nominal; ~8.5-9.0s in cold weather due to RC drift):
//   - 8 hours (3600 * 8s) when tank is < 70% full (distMM > DIST_MOD_FILL_MM) and stable
//   - 4 hours (1800 * 8s) when tank is 70-83% full (DIST_HIGH_ALERT_MM < distMM <= DIST_MOD_FILL_MM)
//   - 2 hours ( 900 * 8s) when tank is >= 83% full (distMM <= DIST_HIGH_ALERT_MM), rising fast, or sensor anomaly
//   - 24 hours (10800 * 8s) deep-discharge hibernate when battery drops below LOW_BAT_HIBERNATE_V
const uint16_t SLEEP_CYCLES_LOW       = 3600;  // 8 hours
const uint16_t SLEEP_CYCLES_MID       = 1800;  // 4 hours
const uint16_t SLEEP_CYCLES_HIGH      = 900;   // 2 hours
const uint16_t SLEEP_CYCLES_HIBERNATE = 10800; // 24 hours

// Distance thresholds (mm below ultrasonic eyes) for adaptive sleep escalation
// Calibrated for 1720mm empty / 220mm full (70% = 670mm, 83% = 475mm, 85% alert = 445mm)
const int DIST_MOD_FILL_MM    = 670;
const int DIST_HIGH_ALERT_MM  = 475;
const int RAPID_RISE_WAKE_MM  = 80;

// Deep-discharge Li-Po cutoff: well below the <=15% (~3.68V) HA alert, safely above 2.6V BOD & 2.4V PCM cutoff.
// Below 0 C, consumer Li-Po ESR rises sharply under the ~4.5mA active MCU load (~80-120mV sag), so lower
// cutoff to 3.32V to avoid false 24h hibernation on freezing winter nights.
const float LOW_BAT_HIBERNATE_V      = 3.42f;
const float LOW_BAT_HIBERNATE_COLD_V = 3.32f;

// Loop delay (ms) between measurements when DEV_MODE == 1.
const unsigned long DEV_INTERVAL_MS = 5000;

// Calibration offset (in deg C) for the ATmega32u4 built-in silicon temperature sensor
const int TEMP_OFFSET_C = 7;

// Minimum physically plausible distance from sensor eyes to liquid surface (mm).
// With sensor lowered ~84 cm on the PVC drop tripod (100% full = 220 mm below eyes), echoes < 120 mm indicate
// condensation droplets or spiderwebs directly on the ultrasonic eyes (rejected as close_fouling instead of 100% FULL).
const int MIN_VALID_DIST_MM = 120;
// Maximum acceptable spread (max - min, mm) across a burst before flagging noisy acoustics
const int MAX_SPREAD_MM = 80;

// SEN0311 with floating RX already averages multiple pings internally every ~300ms;
// 3 processed frames (~0.9s) provide full median + spread filtering while cutting sensor & Pololu LED on-time by ~40%.
const int BURST_SAMPLES = 3;
const unsigned long BURST_TIMEOUT_MS = 1800;

// RF parameters — MUST match firmware/pooping_gateway/pooping_gateway.ino!
const long LORA_FREQ_HZ = 868125E3;
// SF7 (~125 ms air-time vs ~400 ms at SF9) slashes winter Li-Po TX voltage sag 3x while retaining >50 dB link margin
// at verified -71 dBm outdoor RSSI (SX1262 sensitivity at SF7/BW125 is -123 dBm).
const int LORA_SF = 7;
// 14 dBm (~65-85 mA peak total on PA_BOOST) minimizes cold-weather Li-Po voltage sag vs 17-20 dBm (~100-130 mA).
const int LORA_TX_POWER_DBM = 14;

static int prevCleanDistMM = -1;
static uint8_t lowBatCount = 0;
static uint16_t wakeCount = 0;

#if !DEV_MODE
bool isUsbVbusPresent() {
#if defined(USBCON) && defined(USBSTA) && defined(VBUS)
  USBCON |= (1 << OTGPADE);
  delayMicroseconds(50);
  return (USBSTA & (1 << VBUS)) != 0;
#else
  return false;
#endif
}

void shutdownUsbHardware() {
#if defined(USBCON)
  power_usb_enable();                                       // Ensure PRUSB=0 before writing USB registers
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

  // 2. Disable digital input Schmitt triggers on analog & AIN0 pins — critically ADC12 (A9 / VBAT),
  //    which sits permanently at mid-rail (~1.9-2.1V) and would otherwise leak CMOS shoot-through current!
  DIDR0 = 0xFF; // A0..A5
  DIDR1 |= (1 << AIN0D); // Pin 7 (PE6 / RFM95_INT / AIN0)
  DIDR2 |= (1 << ADC8D) | (1 << ADC9D) | (1 << ADC10D) | (1 << ADC11D) | (1 << ADC12D) | (1 << ADC13D);

  // 3. Configure RFM95 DIO0 input & drive unconnected PB0 (SS / Pin 17) LOW so SPI Master can never slip to Slave
  pinMode(RFM95_INT, INPUT);
  pinMode(SS, OUTPUT);
  digitalWrite(SS, LOW);

  // 4. Pull up truly unused digital GPIOs so floating pins never oscillate in humid air
  const uint8_t unusedPins[] = {2, 3, 6, 10, 11, 12, 30};
  for (uint8_t i = 0; i < sizeof(unusedPins); i++) {
    pinMode(unusedPins[i], INPUT_PULLUP);
  }

  // 5. Keep ADC disabled & gated outside the <12ms telemetry read window (~250 uA saving while awake)
  ADCSRA &= ~(1 << ADEN);
  power_adc_disable();

  // 6. Gate permanently unused AVR peripheral clocks (Timer0 stays ON for millis()/delay() while awake)
  power_twi_disable();
  power_timer1_disable();
  power_timer3_disable();
  PRR1 |= (1 << 4); // Timer4 (PRTIM4 bit 4, not defined in older iom32u4.h)
  power_usart1_disable();
}

void enterDeepSleep(uint16_t cycles) {
  // Command SX1276 into 0.2 uA sleep (even after a failed LoRa.begin(), which leaves SX1276 in 1.6 mA STDBY!)
  // and hold NRESET firmly HIGH (same 3.3V rail as RFM95 VDD -> 0.0 uA, never floats in humid/freezing air!).
  LoRa.sleep();
  pinMode(RFM95_RST, OUTPUT);
  digitalWrite(RFM95_RST, HIGH);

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
  for (uint16_t i = 0; i < cycles; i++) {
    LowPower.powerDown(SLEEP_8S, ADC_ON, BOD_OFF);
  }

  pinMode(MISO, INPUT);
  power_spi_enable();
  SPCR = savedSpcr;
}

void sleepSensorDelayMs(unsigned long ms) {
#if DEV_MODE
  delay(ms);
#else
  if (ms >= 500) {
    LowPower.powerDown(SLEEP_500MS, ADC_ON, BOD_OFF);
  } else if (ms >= 350) {
    LowPower.powerDown(SLEEP_250MS, ADC_ON, BOD_OFF);
    LowPower.powerDown(SLEEP_120MS, ADC_ON, BOD_OFF);
  } else {
    delay(ms);
  }
#endif
}

void setup() {
  // Clear any prior Watchdog reset flag immediately so AVR never enters a 16ms WDT boot loop
  MCUSR = 0;
  wdt_disable();

  pinMode(SENSOR_PWR, OUTPUT);
  digitalWrite(SENSOR_PWR, LOW);

  pinMode(STATUS_LED, OUTPUT);
  digitalWrite(STATUS_LED, LOW);

  pinMode(0, INPUT);
  pinMode(1, OUTPUT);
  digitalWrite(1, LOW); // TX1 is unused; hold LOW so it never floats or phantom-powers anything
  pinMode(VBAT_PIN, INPUT);

  configureLowPowerSilicon();

#if DEV_MODE
  digitalWrite(STATUS_LED, HIGH);
  Serial.begin(115200);
  unsigned long serialWait = millis();
  while (!Serial && millis() - serialWait < 3000) {
    delay(10);
  }
  Serial.println(F("\n=== PooPing Node (DEV_MODE=1, ~7s interval) ==="));
  digitalWrite(STATUS_LED, LOW);
#else
  // Only keep USB & LED active for 5s when 5V Micro-USB is physically plugged in (easy IDE upload).
  // On battery-only cold boots / WDT resets in the field, shut down USB immediately (0 ms waste, no brownout loop!).
  if (isUsbVbusPresent()) {
    digitalWrite(STATUS_LED, HIGH);
    delay(5000);
    digitalWrite(STATUS_LED, LOW);
  }
  shutdownUsbHardware();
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
    shutdownUsbHardware();
    digitalWrite(STATUS_LED, HIGH);
    delay(60);
    digitalWrite(STATUS_LED, LOW);
    // Sleep ~15 minutes (112 * 8s) with SX1276 commanded to sleep so it never burns 1.6 mA in STDBY
    enterDeepSleep(112);
#endif
  }

  LoRa.setSpreadingFactor(LORA_SF);
  LoRa.setSignalBandwidth(125E3);
  LoRa.setCodingRate4(5);
  LoRa.setSyncWord(0x12);
  LoRa.setTxPower(LORA_TX_POWER_DBM);
  LoRa.enableCrc();
  LoRa.sleep();
  pinMode(RFM95_RST, OUTPUT);
  digitalWrite(RFM95_RST, HIGH);

#if DEV_MODE
  for (int i = 0; i < 2; i++) {
    digitalWrite(STATUS_LED, HIGH);
    delay(80);
    digitalWrite(STATUS_LED, LOW);
    delay(80);
  }
  Serial.print(F("[OK] RFM95 initialized: 868.125 MHz, SF"));
  Serial.print(LORA_SF);
  Serial.print(F(", BW 125 kHz, CR 4/5, SyncWord 0x12, "));
  Serial.print(LORA_TX_POWER_DBM);
  Serial.println(F(" dBm"));
#endif
}

int sampleBurst(int &distOut, int &spreadOut, uint8_t &qualityOut) {
  while (Serial1.available() > 0) {
    Serial1.read();
  }

  unsigned long start = millis();
  int validReadings[BURST_SAMPLES];
  int count = 0;
  int validChecksumFrames = 0;
  uint8_t frame[4] = {0, 0, 0, 0};
  uint8_t filled = 0;

  // Collect up to BURST_SAMPLES (3) SEN0311 processed frames (~300ms/frame) for median + spread validation.
  // Sliding 4-byte window prevents losing a frame when a payload byte happens to equal 0xFF (e.g. 511/767/1023/1279/1535mm).
  while (millis() - start < BURST_TIMEOUT_MS && count < BURST_SAMPLES) {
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
        validChecksumFrames++;
        int dist = ((int)frame[1] << 8) | frame[2];
        if (dist >= 30 && dist < 4500) {
          validReadings[count++] = dist;
        }
        filled = 0;
      }
    } else {
#if !DEV_MODE
      // Halt CPU clock in IDLE mode until next UART RX byte or 1ms Timer0 tick (~65% MCU current reduction)
      set_sleep_mode(SLEEP_MODE_IDLE);
      sleep_mode();
#endif
    }
  }

  if (count == 0) {
    spreadOut = -1;
    if (validChecksumFrames > 0) {
      distOut = -3;
      qualityOut = 5; // acoustic_blind: UART & SEN0311 alive, but piezo eyes damped (droplets/frost/foam)
    } else {
      distOut = -1;
      qualityOut = 3; // timeout: zero valid UART frames (power/wiring/sensor fault)
    }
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

uint8_t qualityRank(uint8_t q) {
  switch (q) {
    case 0: return 0; // ok
    case 1: return 1; // noisy_spread
    case 2: return 2; // close_fouling
    case 5: return 3; // acoustic_blind (UART alive, eyes damped)
    default: return 4; // timeout (3) / unknown
  }
}

void readDistance(int &distMM, int &spreadMM, uint8_t &quality) {
  // Release D0 to high-Z INPUT before powering SEN0311 so there is never bus contention on SEN0311 TX
  pinMode(0, INPUT);
  digitalWrite(SENSOR_PWR, HIGH);
  sleepSensorDelayMs(500);

  power_usart1_enable();
  Serial1.begin(9600);

  // Arm 8s hardware Watchdog AFTER sleepSensorDelayMs() (LowPower.powerDown uses WDT interrupt & disables it on wake)
  wdt_enable(WDTO_8S);
  int count = sampleBurst(distMM, spreadMM, quality);
  wdt_disable();

  // On any anomaly or sparse burst, wait for continuous 40kHz pulse warm-up and retry once
  if (quality != 0 || count < BURST_SAMPLES) {
    sleepSensorDelayMs(quality == 5 ? 500 : 370);
    wdt_enable(WDTO_8S);
    int retryDist, retrySpread;
    uint8_t retryQuality;
    int retryCount = sampleBurst(retryDist, retrySpread, retryQuality);
    wdt_disable();

    uint8_t currRank = qualityRank(quality);
    uint8_t retryRank = qualityRank(retryQuality);
    bool retryBetter = (retryRank < currRank) ||
                       (retryRank == currRank && retryQuality <= 1 && retryCount >= count &&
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

void readTelemetryAdc(float &vbatOut, int &tempCOut) {
  // Enable ADC solely for this <12ms resting OCV + ambient temperature measurement
  power_adc_enable();
  ADCSRA |= (1 << ADEN);

  // 1. Resting battery OCV on A9 against precision 3.30V AP2112K AVCC (only ~4.5 mA load -> <2 mV LDO dropout down to 3.32V).
  //    16x oversampling (~1.8 ms total) eliminates +-13 mV single-shot 10-bit quantization jitter.
  ADCSRB &= ~(1 << MUX5);
  ADMUX = (1 << REFS0);
  analogReference(DEFAULT);
  analogRead(VBAT_PIN);
  delay(5);
  uint32_t sumAdc = 0;
  for (uint8_t i = 0; i < 16; i++) {
    sumAdc += (uint16_t)analogRead(VBAT_PIN);
  }
  vbatOut = ((float)sumAdc * 6.6f) / (1024.0f * 16.0f);

  // 2. ATmega32u4 on-chip temperature sensor: 2.56V internal reference + MUX5..0 = 100111
  ADMUX = (1 << REFS1) | (1 << REFS0) | 0x07;
  ADCSRB |= (1 << MUX5);
  delay(5); // Allow 2.56V bandgap reference to settle

  ADCSRA |= (1 << ADSC);
  while (ADCSRA & (1 << ADSC));

  ADCSRA |= (1 << ADSC);
  while (ADCSRA & (1 << ADSC));
  int rawTemp = ADCW;
  tempCOut = (rawTemp - 273) + TEMP_OFFSET_C;

  // CRITICAL: Immediately clear REFS1 in ADMUX so the 2.56V internal bandgap shuts off (~80 uA saving),
  // then disable & clock-gate the ADC (~250 uA saving) before starting the multi-second ultrasonic read!
  ADCSRB &= ~(1 << MUX5);
  ADMUX = (1 << REFS0);
  analogReference(DEFAULT);
  ADCSRA &= ~(1 << ADEN);
  power_adc_disable();
}

uint16_t selectSleepCycles(int distMM, uint8_t quality, int deltaUpMM, uint8_t &sleepHoursOut) {
  if (quality == 4) {
    sleepHoursOut = 24;
    return SLEEP_CYCLES_HIBERNATE;
  }
  if (quality != 0 || distMM <= 0 || distMM <= DIST_HIGH_ALERT_MM || deltaUpMM >= RAPID_RISE_WAKE_MM) {
    sleepHoursOut = 2;
    return SLEEP_CYCLES_HIGH;
  }
  if (distMM <= DIST_MOD_FILL_MM) {
    sleepHoursOut = 4;
    return SLEEP_CYCLES_MID;
  }
  sleepHoursOut = 8;
  return SLEEP_CYCLES_LOW;
}

void loop() {
  // Monotonic wake counter since boot (1, 2, 3...) — lets backend immediately detect unexpected cold brownout resets
  wakeCount++;
  if (wakeCount == 0) {
    wakeCount = 2; // On 16-bit wrap (~60 years), avoid 1 so backend never mistakes wrap for a reboot
  }

  // Measure resting battery OCV and ambient die temperature FIRST (before ultrasonic load & MCU self-heating)
  float vbat = 0.0f;
  int tempC = 0;
  readTelemetryAdc(vbat, tempC);

  const float hibernateCutoffV = (tempC < 0) ? LOW_BAT_HIBERNATE_COLD_V : LOW_BAT_HIBERNATE_V;
  if (vbat > 2.50f && vbat < hibernateCutoffV) {
    if (lowBatCount < 10) lowBatCount++;
  } else {
    lowBatCount = 0;
  }

  int distMM = -1;
  int spreadMM = -1;
  uint8_t quality = 3;

#if !DEV_MODE
  if (lowBatCount >= 2) {
    // Deep-discharge Li-Po protection: skip ultrasonic load and hibernate 24h until recharged
    quality = 4;
  } else {
    readDistance(distMM, spreadMM, quality);
  }
#else
  readDistance(distMM, spreadMM, quality);
#endif

  int deltaUpMM = (prevCleanDistMM > 0 && distMM > 0) ? (prevCleanDistMM - distMM) : 0;
  if (distMM > 0 && quality <= 1) {
    prevCleanDistMM = distMM;
  }

  uint8_t nextSleepHours = 0;
  uint16_t sleepCycles = selectSleepCycles(distMM, quality, deltaUpMM, nextSleepHours);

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
  LoRa.print(vbat, 3);
  LoRa.print(",\"t\":");
  LoRa.print(tempC);
  LoRa.print(",\"s\":");
  LoRa.print(spreadMM);
  LoRa.print(",\"q\":");
  LoRa.print(quality);
  LoRa.print(",\"n\":");
  LoRa.print(nextSleepHours);
  LoRa.print(",\"c\":");
  LoRa.print(wakeCount);
  LoRa.print("}");
  LoRa.endPacket();
  wdt_disable();

#if DEV_MODE
  LoRa.sleep();
  pinMode(RFM95_RST, OUTPUT);
  digitalWrite(RFM95_RST, HIGH);
  digitalWrite(STATUS_LED, LOW);

  Serial.print(F("TX -> {\"id\":\""));
  Serial.print(F(NODE_ID));
  Serial.print(F("\",\"d\":"));
  Serial.print(distMM);
  Serial.print(F(",\"v\":"));
  Serial.print(vbat, 3);
  Serial.print(F(",\"t\":"));
  Serial.print(tempC);
  Serial.print(F(",\"s\":"));
  Serial.print(spreadMM);
  Serial.print(F(",\"q\":"));
  Serial.print(quality);
  Serial.print(F(",\"n\":"));
  Serial.print(nextSleepHours);
  Serial.print(F(",\"c\":"));
  Serial.print(wakeCount);
  Serial.print(F("}  ("));
  if (quality == 0) Serial.print(F("OK"));
  else if (quality == 1) Serial.print(F("NOISY_SPREAD"));
  else if (quality == 2) {
    Serial.print(F("CLOSE_FOULING_<"));
    Serial.print(MIN_VALID_DIST_MM);
    Serial.print(F("mm"));
  } else if (quality == 4) Serial.print(F("LOW_BAT_HIBERNATE"));
  else if (quality == 5) Serial.print(F("ACOUSTIC_BLIND"));
  else Serial.print(F("SENSOR_TIMEOUT"));
  Serial.println(F(")"));

  delay(DEV_INTERVAL_MS);
#else
  enterDeepSleep(sleepCycles);
#endif
}
