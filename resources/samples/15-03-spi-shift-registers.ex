name: «SPI_16_LED¦SPI_16_LEDs»
title: «Üç pinle 16 LED (donanım SPI)¦16 LEDs on three pins (hardware SPI)»
cat: bus
boards: avr
parts: «2 adet 74HC595, 16 LED, 16 adet 1 kΩ direnç¦2 chips 74HC595, 16 LEDs, 16 resistors of 1 kΩ»
wiring: «İki çipte de: SCK (Uno 13) → SRCLK (11), pin 10 → RCLK (12), OE (13) → GND, SRCLR (10) → 5V, 16 → 5V, 8 → GND. MOSI (Uno 11) → yalnız ilk çipin SER girişi (14), onun QH' çıkışı (9) → ikinci çipin SER girişi. Q çıkışları → direnç → LED → GND¦On both chips: SCK (Uno 13) → SRCLK (11), pin 10 → RCLK (12), OE (13) → GND, SRCLR (10) → 5V, 16 → 5V, 8 → GND. MOSI (Uno 11) → SER (14) of the first chip only, its QH' (9) → SER of the second. Outputs Q → resistor → LED → GND»
about: «SPI donanımı bitleri kendisi kaydırır; aynı işi shiftOut() ile pin pin yapmaktan çok daha hızlıdır. Program açılışta ikisini de ölçer. Çıkışlar ancak RCLK yükselince, hepsi aynı anda değişir.¦The SPI hardware shifts the bits by itself and is much faster than shiftOut(), which moves every pin in software. The program measures both at the start. The outputs change only when RCLK rises, all at the same moment.»
try: «Üçüncü bir çip ekle ve goster() içine bir transfer() daha koy: pin sayısı yine üçtür.¦Add a third chip and one more transfer() in show(): it still takes three pins.»
---
#include <SPI.h>

const int «MANDAL¦LATCH» = 10;
const SPISettings «HIZLI¦FAST»(4000000, MSBFIRST, SPI_MODE0);

void «mandalla¦latch»() {
  digitalWrite(«MANDAL¦LATCH», HIGH);
  digitalWrite(«MANDAL¦LATCH», LOW);
}

void «goster¦show»(uint16_t «lambalar¦lamps») {
  SPI.beginTransaction(«HIZLI¦FAST»);
  SPI.transfer16(«lambalar¦lamps»);  // «Önce giden bayt ikinci çipe kadar ilerler.¦The byte sent first moves on into the second chip.»
  SPI.endTransaction();
  «mandalla¦latch»();
}

void «yazilimlaGoster¦showInSoftware»(uint16_t «lambalar¦lamps») {
  shiftOut(MOSI, SCK, MSBFIRST, «lambalar¦lamps» >> 8);
  shiftOut(MOSI, SCK, MSBFIRST, «lambalar¦lamps»);
  «mandalla¦latch»();
}

float «olc¦measure»(void (*«is¦job»)(uint16_t)) {  // «Bir çağrının süresi (µs)¦Time of one call in µs»
  unsigned long «bas¦start» = micros();
  for (int i = 0; i < 500; i++) «is¦job»(0);
  return (micros() - «bas¦start») / 500.0;
}

void setup() {
  Serial.begin(115200);
  pinMode(«MANDAL¦LATCH», OUTPUT);
  pinMode(MOSI, OUTPUT);
  pinMode(SCK, OUTPUT);
  Serial.print("shiftOut: ");
  Serial.print(«olc¦measure»(«yazilimlaGoster¦showInSoftware»));  // «SPI açılmadan önce: sonra bu pinler donanımındır.¦Before SPI starts: afterwards these pins belong to the hardware.»
  SPI.begin();
  Serial.print(" us, SPI: ");
  Serial.print(«olc¦measure»(«goster¦show»));
  Serial.println(" us");
}

void loop() {
  // «Üç lambalık bir ışık gidip gelir.¦A light of three lamps runs back and forth.»
  for (int i = 0; i < 13; i++) {
    «goster¦show»(0b111U << i);
    delay(60);
  }
  for (int i = 13; i > 0; i--) {
    «goster¦show»(0b111U << i);
    delay(60);
  }
}
