/*
 * PooPing Gateway — Heltec WiFi LoRa 32 V3 (ESP32-S3 + SX1262 + 0.96" OLED)
 *
 * Receives raw 868.125 MHz LoRa JSON telemetry from the Adafruit Feather 32u4 RFM95
 * septic tank sensor node, appends live RSSI & SNR, shows status on the onboard OLED,
 * and forwards one clean JSON line per packet over USB-C Serial (9600 8N1) directly to
 * `backend/pooping_backend.py` running on a Linux host (Docker or systemd).
 *
 * Arduino IDE Setup:
 *   1. Additional Boards Manager URL:
 *      https://espressif.github.io/arduino-esp32/package_esp32_index.json
 *   2. Boards Manager: install "esp32" by Espressif Systems
 *      Select Board: Tools -> Board -> esp32 -> Heltec WiFi LoRa 32(V3)
 *   3. Library Manager:
 *      - "RadioLib" by Jan Gromes (v8+)
 *      - "U8g2" by oliver  (only needed when ENABLE_OLED == 1)
 *
 * IMPORTANT: Always connect an 868 MHz antenna to the IPEX 1.0 (U.FL) jack before powering on!
 */

#include <SPI.h>
#include <RadioLib.h>

// Set to 0 if you want to compile without the U8g2 OLED library
#define ENABLE_OLED 1

#if ENABLE_OLED
#include <U8g2lib.h>
#endif

// Heltec WiFi LoRa 32 V3 Hardware Pinout (ESP32-S3)
#define LORA_NSS   8
#define LORA_SCK   9
#define LORA_MOSI 10
#define LORA_MISO 11
#define LORA_RST  12
#define LORA_BUSY 13
#define LORA_DIO1 14

#define VEXT_PIN  36   // Pull LOW to power onboard 0.96" OLED
#define LED_PIN   35   // Onboard white status LED
#define PRG_BTN   0    // Onboard PRG/USER button (active LOW) — wakes OLED screen
#define OLED_SDA  17
#define OLED_SCL  18
#define OLED_RST  21

// Auto-sleep OLED after 5 minutes of inactivity to prevent SSD1306 burn-in on 24/7 USB power.
// Wakes automatically on every incoming LoRa packet or PRG button press. Set to 0 to keep always on.
const unsigned long OLED_SLEEP_MS = 300000UL;

// Defensive continuous-RX watchdog interval (1 hour): re-arms SX1262 RX if no IRQ occurred
const unsigned long RX_WATCHDOG_MS = 3600000UL;

// RF parameters — MUST match firmware/pooping_node/pooping_node.ino exactly! (RadioLib v8 uses Hz)
const uint32_t LORA_FREQ_HZ   = 868125000UL;                    // 868.125 MHz
const uint32_t LORA_BW_HZ     = 125000UL;                       // 125.0 kHz
const uint8_t  LORA_SF        = 7;                              // SF7 matches node (3x shorter winter TX pulse)
const uint8_t  LORA_CR        = 5;                              // 4/5
const uint8_t  LORA_SYNC_WORD = RADIOLIB_LORA_SYNC_WORD_PRIVATE;// 0x12 (maps to 0x1424 on SX1262 -> matches RFM95 0x12)
const int8_t   LORA_TX_POWER  = 10;                             // RX-only gateway
const uint16_t LORA_PREAMBLE  = 8;                              // Matches Sandeep Mistry arduino-LoRa default

// Matches backend/pooping_backend.py default BAUD_RATE=9600
const unsigned long SERIAL_BAUD = 9600;

SX1262 radio = new Module(LORA_NSS, LORA_DIO1, LORA_RST, LORA_BUSY);

#if ENABLE_OLED
U8G2_SSD1306_128X64_NONAME_F_SW_I2C u8g2(U8G2_R0, OLED_SCL, OLED_SDA, OLED_RST);
#endif

volatile bool packetReceived = false;

unsigned long rxCount = 0;
unsigned long lastRxMs = 0;
unsigned long lastRxArmMs = 0;
unsigned long lastOledMs = 0;
unsigned long oledActiveUntilMs = 0;
bool oledSleeping = false;
uint8_t consecutiveRxErrors = 0;

String lastNodeId  = "PooPing";
String lastDistStr = "--";
String lastVbatStr = "--";
String lastTempStr = "--";
String lastQualStr = "-";
float  lastRssi    = 0.0;
float  lastSnr     = 0.0;

#if defined(ESP8266) || defined(ESP32)
ICACHE_RAM_ATTR
#endif
void onPacketReceived(void) {
  packetReceived = true;
}

// Lightweight JSON value extractor for the OLED summary (no extra JSON library required)
String extractJsonField(const String &json, const char *key) {
  String pattern = String("\"") + key + "\":";
  int idx = json.indexOf(pattern);
  if (idx < 0) return "--";
  idx += pattern.length();
  while (idx < (int)json.length() && (json[idx] == ' ' || json[idx] == '"')) {
    idx++;
  }
  int end = idx;
  while (end < (int)json.length() && json[end] != ',' && json[end] != '}' && json[end] != '"') {
    end++;
  }
  if (end <= idx) return "--";
  return json.substring(idx, end);
}

#if ENABLE_OLED
void wakeOled() {
  if (oledSleeping) {
    u8g2.setPowerSave(0);
    oledSleeping = false;
  }
  oledActiveUntilMs = millis() + OLED_SLEEP_MS;
}

void drawOledStatus(const char *statusLine = nullptr) {
  u8g2.clearBuffer();
  u8g2.setFont(u8g2_font_6x10_tf);

  char buf[32];
  if (rxCount > 0) {
    snprintf(buf, sizeof(buf), "%.12s #%lu", lastNodeId.c_str(), rxCount);
  } else {
    snprintf(buf, sizeof(buf), "PooPing GW   #%lu", rxCount);
  }
  u8g2.drawStr(0, 10, buf);
  u8g2.drawHLine(0, 13, 128);

  if (statusLine != nullptr) {
    u8g2.drawStr(0, 30, statusLine);
    u8g2.drawStr(0, 44, "868.125MHz SF7 BW125");
    u8g2.drawStr(0, 58, "Waiting for Feather..");
  } else if (rxCount == 0) {
    u8g2.drawStr(0, 28, "Listening 868.125MHz");
    u8g2.drawStr(0, 41, "SF7 BW125 CR4/5 0x12");
    u8g2.drawStr(0, 56, "Waiting for packet..");
  } else {
    snprintf(buf, sizeof(buf), "Dist: %s mm  Q:%s", lastDistStr.c_str(), lastQualStr.c_str());
    u8g2.drawStr(0, 26, buf);

    snprintf(buf, sizeof(buf), "Bat: %sV   T:%sC", lastVbatStr.c_str(), lastTempStr.c_str());
    u8g2.drawStr(0, 39, buf);

    snprintf(buf, sizeof(buf), "RSSI:%.0fdBm SNR:%.1f", lastRssi, lastSnr);
    u8g2.drawStr(0, 51, buf);

    unsigned long ageS = (millis() - lastRxMs) / 1000;
    if (ageS < 60) {
      snprintf(buf, sizeof(buf), "Last RX: %lus ago", ageS);
    } else if (ageS < 3600) {
      snprintf(buf, sizeof(buf), "Last RX: %lum %lus", ageS / 60, ageS % 60);
    } else {
      snprintf(buf, sizeof(buf), "Last RX: %luh %lum", ageS / 3600, (ageS % 3600) / 60);
    }
    u8g2.drawStr(0, 63, buf);
  }

  u8g2.sendBuffer();
}
#endif

int16_t initRadio() {
  // Heltec WiFi LoRa 32 V3 uses a 1.8V DIO3-powered TCXO (set before begin() in RadioLib v8)
  radio.tcxoVoltage = RadioLibTCXOVoltage_t::Voltage1V8;

  ConfigLoRa_t config;
  config.frequency = LORA_FREQ_HZ;
  config.bandwidth = LORA_BW_HZ;
  config.spreadingFactor = LORA_SF;
  config.codingRate = LORA_CR;
  config.syncWord = LORA_SYNC_WORD;
  config.power = LORA_TX_POWER;
  config.preambleLength = LORA_PREAMBLE;

  int16_t state = radio.begin(config);
  if (state != RADIOLIB_ERR_NONE) {
    return state;
  }

  radio.setCRC(2); // Standard 2-byte LoRa CRC (matches RFM95 LoRa.enableCrc())
  radio.setDio2AsRfSwitch(true);
  radio.setIrqAction(onPacketReceived);
  int16_t rxState = radio.startReceive();
  if (rxState == RADIOLIB_ERR_NONE) {
    lastRxArmMs = millis();
  }
  return rxState;
}

void setup() {
  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, HIGH);
  pinMode(PRG_BTN, INPUT_PULLUP);

  // Enable Vext (active LOW) so the onboard OLED powers up
  pinMode(VEXT_PIN, OUTPUT);
  digitalWrite(VEXT_PIN, LOW);
  delay(50);

  Serial.begin(SERIAL_BAUD);
  delay(300);

#if ENABLE_OLED
  u8g2.begin();
  u8g2.setContrast(80); // Moderate brightness prevents OLED burn-in on 24/7 USB power
  wakeOled();
  drawOledStatus("Starting SX1262...");
#endif

  // Note: status lines start with '#' (no '{...}') so pooping_backend.py safely ignores them
  Serial.println(F("# === PooPing Heltec V3 Gateway (9600 8N1) ==="));

  SPI.begin(LORA_SCK, LORA_MISO, LORA_MOSI, LORA_NSS);

  int16_t state = RADIOLIB_ERR_UNKNOWN;
  for (uint8_t attempt = 1; attempt <= 10; attempt++) {
    state = initRadio();
    if (state == RADIOLIB_ERR_NONE) {
      break;
    }
    Serial.print(F("# [ERROR] SX1262 init attempt "));
    Serial.print(attempt);
    Serial.print(F("/10 failed, code: "));
    Serial.println(state);
#if ENABLE_OLED
    char errBuf[28];
    snprintf(errBuf, sizeof(errBuf), "SX1262 ERR: %d (%u)", state, attempt);
    drawOledStatus(errBuf);
#endif
    for (uint8_t b = 0; b < 6; b++) {
      digitalWrite(LED_PIN, !digitalRead(LED_PIN));
      delay(250);
    }
    delay(1500);
  }

  if (state != RADIOLIB_ERR_NONE) {
    Serial.println(F("# [FATAL] SX1262 failed 10x, restarting ESP32..."));
    delay(200);
    ESP.restart();
  }

  digitalWrite(LED_PIN, LOW);
  Serial.println(F("# [OK] Listening: 868.125 MHz, SF7, BW 125 kHz, CR 4/5, SyncWord 0x12, CRC ON"));
#if ENABLE_OLED
  drawOledStatus();
#endif
}

void loop() {
  if (packetReceived) {
    packetReceived = false;

    String rawPayload;
    int16_t state = radio.readData(rawPayload);
    float rssi = radio.getRSSI();
    float snr = radio.getSNR();

    // Immediately re-arm receiver and verify state so 24/7 operation can never silently stall
    int16_t rxState = radio.startReceive();
    if (rxState != RADIOLIB_ERR_NONE) {
      consecutiveRxErrors++;
      Serial.print(F("# [WARN] startReceive failed, code: "));
      Serial.println(rxState);
      if (consecutiveRxErrors >= 3) {
        Serial.println(F("# [WARN] Re-initializing SX1262 radio..."));
        if (initRadio() == RADIOLIB_ERR_NONE) {
          consecutiveRxErrors = 0;
          Serial.println(F("# [OK] SX1262 recovered"));
        }
      }
    } else {
      consecutiveRxErrors = 0;
      lastRxArmMs = millis();
    }

    if (state == RADIOLIB_ERR_NONE) {
      rawPayload.trim();
      if (rawPayload.length() > 0) {
        digitalWrite(LED_PIN, HIGH);

        rxCount++;
        lastRxMs = millis();
        lastRssi = rssi;
        lastSnr = snr;

        // Inject rssi & snr directly into JSON object for pooping_backend.py
        int closeBrace = rawPayload.lastIndexOf('}');
        if (rawPayload.startsWith("{") && closeBrace > 0) {
          String enriched = rawPayload.substring(0, closeBrace);
          enriched += ",\"rssi\":";
          enriched += String(rssi, 1);
          enriched += ",\"snr\":";
          enriched += String(snr, 1);
          enriched += "}";
          Serial.println(enriched);

          String nodeId = extractJsonField(rawPayload, "id");
          lastNodeId  = (nodeId != "--") ? nodeId : "PooPing";
          lastDistStr = extractJsonField(rawPayload, "d");
          lastVbatStr = extractJsonField(rawPayload, "v");
          lastTempStr = extractJsonField(rawPayload, "t");
          lastQualStr = extractJsonField(rawPayload, "q");
        } else {
          // Non-JSON frame: log as comment so backend ignores it cleanly
          Serial.print(F("# [RAW] "));
          Serial.print(rawPayload);
          Serial.print(F(" (RSSI="));
          Serial.print(rssi, 1);
          Serial.print(F(" SNR="));
          Serial.print(snr, 1);
          Serial.println(F(")"));
        }

#if ENABLE_OLED
        wakeOled();
        drawOledStatus();
        lastOledMs = millis();
#endif
        delay(40);
        digitalWrite(LED_PIN, LOW);
      }
    } else if (state == RADIOLIB_ERR_CRC_MISMATCH) {
      Serial.print(F("# [WARN] CRC mismatch (RSSI="));
      Serial.print(rssi, 1);
      Serial.print(F(" SNR="));
      Serial.print(snr, 1);
      Serial.println(F(")"));
    } else {
      Serial.print(F("# [WARN] readData error: "));
      Serial.println(state);
    }
  }

  unsigned long now = millis();

  // Periodic defensive RX re-arm so an ESD glitch without a DIO1 edge can never leave SX1262 deaf
  if (now - lastRxArmMs >= RX_WATCHDOG_MS) {
    int16_t wdState = radio.startReceive();
    if (wdState == RADIOLIB_ERR_NONE) {
      lastRxArmMs = now;
    } else {
      Serial.print(F("# [WARN] Periodic RX watchdog failed, re-initializing SX1262: "));
      Serial.println(wdState);
      if (initRadio() == RADIOLIB_ERR_NONE) {
        Serial.println(F("# [OK] SX1262 watchdog recovered"));
      } else {
        lastRxArmMs = now; // retry again next cycle without spamming serial
      }
    }
  }

#if ENABLE_OLED
  // PRG button wakes the OLED on demand
  if (digitalRead(PRG_BTN) == LOW) {
    wakeOled();
    drawOledStatus();
    lastOledMs = now;
  }

  if (OLED_SLEEP_MS > 0 && !oledSleeping && (long)(now - oledActiveUntilMs) >= 0) {
    u8g2.setPowerSave(1);
    oledSleeping = true;
  } else if (!oledSleeping && rxCount > 0 && (now - lastOledMs >= 1000)) {
    // Refresh OLED "Last RX: Xs ago" timer once per second while awake
    lastOledMs = now;
    drawOledStatus();
  }
#endif
}
