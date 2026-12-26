name: «OLED_Yazi_ve_Cubuk¦OLED_Text_and_Bar»
title: «OLED ekranda yazı ve çubuk¦Text and a bar on an OLED»
cat: display
boards: avr
lib: Adafruit SSD1306, Adafruit GFX Library
parts: «128×64 I2C OLED ekran (SSD1306), potansiyometre¦128×64 I2C OLED display (SSD1306), potentiometer»
wiring: «VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (Uno'da A4 ve A5). Potansiyometrenin ortası → A0, iki ucu 5V ve GND¦VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (A4 and A5 on an Uno). Middle of the potentiometer → A0, ends to 5V and GND»
about: «Çizim önce kartın belleğindeki 1024 baytlık bir resimde hazırlanır, display() onu tek seferde ekrana yollar. Bu yüzden yarım çizilmiş bir ekran hiç görünmez.¦Everything is first drawn into a picture of 1024 bytes in the memory of the board, and display() sends it in one go. That is why you never see a half-drawn screen.»
try: «display.display() satırını sil: program çalışır ama ekranda hiçbir şey değişmez.¦Remove the line display.display(): the program runs, but the screen never changes.»
---
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <Wire.h>

const byte «ADRES¦ADDRESS» = 0x3C;  // «Bazı ekranlarda 0x3D¦0x3D on some displays»
Adafruit_SSD1306 «ekran¦display»(128, 64, &Wire, -1);  // «-1: ayrı bir RESET bacağı yok¦-1: no separate RESET pin»

// «begin() yalnız bellek yetmezse false döner; ekranın takılı olup olmadığını söylemez. Bunu adresine seslenerek kendimiz sorarız.¦begin() only returns false when memory runs out; it does not tell whether a display is there. So we call its address ourselves.»
bool «ekranVar¦displayAnswers»() {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  return Wire.endTransmission() == 0;
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
  while (!«ekranVar¦displayAnswers»()) {
    Serial.println(F("«0x3C adresinde ekran yok: SDA, SCL ve beslemeyi kontrol et¦No display at 0x3C: check SDA, SCL and power»"));
    delay(2000);
  }
  if (!«ekran¦display».begin(SSD1306_SWITCHCAPVCC, «ADRES¦ADDRESS»)) {
    Serial.println(F("«Bellek yetmedi¦Not enough memory»"));
    while (true) delay(1000);
  }
  «ekran¦display».setTextColor(SSD1306_WHITE);
  Serial.println(F("«Ekran hazir¦Display ready»"));
}

void loop() {
  int «yuzde¦percent» = map(analogRead(A0), 0, 1023, 0, 100);

  «ekran¦display».clearDisplay();
  «ekran¦display».setTextSize(1);  // «6×8 nokta¦6×8 dots»
  «ekran¦display».setCursor(0, 0);
  «ekran¦display».print(F("«Seviye¦Level»"));
  «ekran¦display».setTextSize(3);  // «Üç kat büyük: 18×24 nokta¦Three times as big: 18×24 dots»
  «ekran¦display».setCursor(0, 14);
  «ekran¦display».print(«yuzde¦percent»);
  «ekran¦display».print('%');
  «ekran¦display».drawRect(0, 48, 128, 16, SSD1306_WHITE);  // x, y, «genişlik, yükseklik¦width, height»
  «ekran¦display».fillRect(3, 51, 122L * «yuzde¦percent» / 100, 10, SSD1306_WHITE);
  «ekran¦display».display();
  delay(50);
}
