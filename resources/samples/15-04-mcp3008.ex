name: «SPI_MCP3008¦SPI_ADC_MCP3008»
title: «SPI ile 8 analog giriş ekle (MCP3008)¦Add 8 analog inputs over SPI (MCP3008)»
cat: bus
parts: «MCP3008, potansiyometre ya da analog algılayıcı¦MCP3008, a potentiometer or an analog sensor»
wiring: «VDD (16) ve VREF (15) → kartın besleme gerilimi, AGND (14) ve DGND (9) → GND, CLK (13) → SCK, DOUT (12) → MISO, DIN (11) → MOSI, CS (10) → SS. Uno'da SCK 13, MISO 12, MOSI 11, SS 10. Algılayıcı → CH0 (1)¦VDD (16) and VREF (15) → supply voltage of the board, AGND (14) and DGND (9) → GND, CLK (13) → SCK, DOUT (12) → MISO, DIN (11) → MOSI, CS (10) → SS. On an Uno: SCK 13, MISO 12, MOSI 11, SS 10. Sensor → CH0 (1)»
about: «SPI'da gönderme ve alma aynı anda olur: üç bayt yollarken üç bayt gelir ve ölçüm onların içindedir. Tek analog girişi olan ESP8266 gibi kartlara sekiz giriş kazandırır.¦With SPI, sending and receiving happen at the same time: three bytes go out, three come back, and the reading is inside them. It gives eight inputs to boards such as the ESP8266, which has only one.»
try: «Çipi çıkar: MISO'daki iç direnç hattı 1'e çeker, program bunu “çip yok” diye anlar. Simülatörde çip olmadığı için hep 0 okunur.¦Pull the chip out: the internal resistor on MISO holds the line at 1 and the program reports a missing chip. The simulator has no such chip and always reads 0.»
---
#include <SPI.h>

#if defined(ARDUINO_ARCH_AVR) || defined(ARDUINO_ARCH_MEGAAVR) || defined(ARDUINO_ARCH_RENESAS_UNO)
const int CS_PIN = 10;  // «Leonardo'da SS dışarı çıkmaz, 10 bu 5 V'luk kartların hepsinde olur.¦The Leonardo has no SS on its header; 10 works on all these 5 V boards.»
const float SUPPLY = 5.0;  // «VREF'e bağladığın gerilim¦The voltage you connect to VREF»
#else
const int CS_PIN = SS;
const float SUPPLY = 3.3;
#endif
const SPISettings «AYAR¦SETTINGS»(1000000, MSBFIRST, SPI_MODE0);  // «Çip 3,3 V ile de bu hıza yetişir.¦The chip keeps up with this speed at 3.3 V too.»

// «0-1023 arası ölçüm; çip yoksa -1¦A reading from 0 to 1023, or -1 without a chip»
int «oku¦readChannel»(byte «kanal¦channel») {
  SPI.beginTransaction(«AYAR¦SETTINGS»);
  digitalWrite(CS_PIN, LOW);
  SPI.transfer(0x01);                                    // «Başla biti¦Start bit»
  byte «ust¦high» = SPI.transfer(0x80 | «kanal¦channel» << 4);  // «1: tek uçlu ölçüm, sonra kanal numarası¦1: single-ended, then the channel number»
  byte «alt¦low» = SPI.transfer(0);
  digitalWrite(CS_PIN, HIGH);                            // «Ölçümü bitirir; çip sıradakini bekler.¦Ends the reading; the chip waits for the next one.»
  SPI.endTransaction();
  if («ust¦high» & 0x04) return -1;  // «Çip sonuçtan önce hep bir 0 gönderir.¦The chip always sends a 0 before the result.»
  return («ust¦high» & 0x03) << 8 | «alt¦low»;
}

void setup() {
  Serial.begin(115200);
  digitalWrite(CS_PIN, HIGH);
  pinMode(CS_PIN, OUTPUT);
  SPI.begin();
#ifdef ARDUINO_ARCH_AVR
  pinMode(MISO, INPUT_PULLUP);
#endif
}

void loop() {
  if («oku¦readChannel»(0) < 0) {
    Serial.println("«cip yok: CS ve MISO kablolarina bak¦no chip: check the CS and MISO wires»");
    delay(1000);
    return;
  }
  for (byte k = 0; k < 8; k++) {
    Serial.print("CH");
    Serial.print(k);
    Serial.print(':');
    Serial.print(«oku¦readChannel»(k) * SUPPLY / 1024, 3);
    Serial.print(k < 7 ? ' ' : '\n');
  }
  delay(200);
}
