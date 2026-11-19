#include <SPI.h>
#include <LoRa.h>
#include <LowPower.h>
#include <avr/power.h>

#define RFM95_CS   8
#define RFM95_RST  4
#define RFM95_INT  7
#define VBAT_PIN   A9
#define SENSOR_PWR 5
#define STATUS_LED 13

// 1350 * 8s = 10800s (3 hours). Set to 2 (16s) for bench testing.
const int SLEEP_CYCLES = 1350;

// Optional calibration offset (in deg C) for the ATmega32u4 built-in silicon temperature sensor
const int TEMP_OFFSET_C = 0;

// 868.125 MHz matches Channel 18 (850.125 + 18 * 1.0 MHz) on SB Components 26579
const long LORA_FREQ_HZ = 868125E3;

void setup() {
  pinMode(SENSOR_PWR, OUTPUT);
  digitalWrite(SENSOR_PWR, LOW);

  pinMode(STATUS_LED, OUTPUT);
  digitalWrite(STATUS_LED, HIGH);

  pinMode(0, INPUT);
  pinMode(1, INPUT);

  // 5-second startup window (LED solid ON) before USB detach so new firmware can be uploaded easily after reset
  delay(5000);
  digitalWrite(STATUS_LED, LOW);

  LoRa.setPins(RFM95_CS, RFM95_RST, RFM95_INT);
  if (!LoRa.begin(LORA_FREQ_HZ)) {
    // Rapid blink + deep sleep loop if radio fails to initialize (avoids draining battery in a busy loop)
    while (1) {
      for (int i = 0; i < 5; i++) {
        digitalWrite(STATUS_LED, HIGH);
        delay(100);
        digitalWrite(STATUS_LED, LOW);
        delay(100);
      }
      LowPower.powerDown(SLEEP_8S, ADC_OFF, BOD_OFF);
    }
  }

  LoRa.setSpreadingFactor(9);
  LoRa.setSignalBandwidth(125E3);
  LoRa.setCodingRate4(5);
  LoRa.setSyncWord(0x12);
  LoRa.setTxPower(17);
  LoRa.enableCrc();
  LoRa.sleep();

  // Two short blinks confirm LoRa radio initialized OK
  for (int i = 0; i < 2; i++) {
    digitalWrite(STATUS_LED, HIGH);
    delay(80);
    digitalWrite(STATUS_LED, LOW);
    delay(80);
  }

#if defined(USBCON)
  USBDevice.detach();
#endif
}

int readDistanceMM() {
  digitalWrite(SENSOR_PWR, HIGH);
  delay(500);

  Serial1.begin(9600);
  while (Serial1.available() > 0) {
    Serial1.read();
  }

  unsigned long start = millis();
  int validReadings[3];
  int count = 0;

  // 2500ms timeout allows SEN0311 averaging filter (~300ms/frame) to output 3 stable frames
  while (millis() - start < 2500 && count < 3) {
    if (Serial1.available() >= 4) {
      if (Serial1.read() == 0xFF) {
        uint8_t h = Serial1.read();
        uint8_t l = Serial1.read();
        uint8_t sum = Serial1.read();
        if (((0xFF + h + l) & 0xFF) == sum) {
          int dist = (h << 8) | l;
          if (dist > 30 && dist < 4500) {
            validReadings[count++] = dist;
          }
        }
      }
    }
  }

  // Prevent phantom powering of SEN0311 through AVR UART ESD diodes
  Serial1.end();
  pinMode(0, INPUT);
  pinMode(1, INPUT);
  digitalWrite(SENSOR_PWR, LOW);

  if (count == 0) return -1;
  if (count == 1) return validReadings[0];
  if (count == 2) return (validReadings[0] + validReadings[1]) / 2;

  // 3-sample median filter rejects any single spurious acoustic reflection
  for (int i = 0; i < 2; i++) {
    for (int j = i + 1; j < 3; j++) {
      if (validReadings[j] < validReadings[i]) {
        int tmp = validReadings[i];
        validReadings[i] = validReadings[j];
        validReadings[j] = tmp;
      }
    }
  }
  return validReadings[1];
}

float readBatteryVoltage() {
  // Ensure default 3.3V AVCC reference and MUX5 cleared before reading A9
  ADCSRB &= ~(1 << MUX5);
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

  // Restore standard 3.3V AVCC reference for subsequent analogRead() calls
  ADCSRB &= ~(1 << MUX5);
  analogReference(DEFAULT);

  return (raw - 273) + TEMP_OFFSET_C;
}

void enterDeepSleep(int cycles) {
  LoRa.sleep();
  ADCSRA &= ~(1 << ADEN);

  for (int i = 0; i < cycles; i++) {
    LowPower.powerDown(SLEEP_8S, ADC_OFF, BOD_OFF);
  }

  ADCSRA |= (1 << ADEN);
}

void loop() {
  int distMM = readDistanceMM();
  float vbat = readBatteryVoltage();
  int tempC = readInternalTempC();

  LoRa.idle();
  LoRa.beginPacket();
  LoRa.print("{\"d\":");
  LoRa.print(distMM);
  LoRa.print(",\"v\":");
  LoRa.print(vbat, 2);
  LoRa.print(",\"t\":");
  LoRa.print(tempC);
  LoRa.print("}");
  LoRa.endPacket();

  enterDeepSleep(SLEEP_CYCLES);
}
