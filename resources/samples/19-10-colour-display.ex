name: «Renkli_Ekran¦Colour_Display»
title: «Titremeyen renkli ekran: sayı ve grafik (ST7735)¦Colour display without flicker: number and graph (ST7735)»
cat: display
boards: avr, megaavr, samd, renesas_uno, esp8266, esp32, pico, nrf52
lib: Adafruit ST7735 and ST7789 Library, Adafruit GFX Library
parts: «1,8 inç 128x160 SPI TFT ekran (ST7735), 10 kΩ potansiyometre; 5 V kartta 74HC4050 ya da 74LVC245 tampon¦1.8 inch 128x160 SPI TFT display (ST7735), 10 kΩ potentiometer; a 74HC4050 or 74LVC245 buffer on a 5 V board»
wiring: «Ekran: SCK ve SDA (MOSI) → kartın SPI saat ve veri pinleri (Uno'da 13 ve 11), CS → 5, DC (A0 da yazabilir) → 4, RST → 2, LED → 3.3V, VCC → modülün yazdığı gerilim, GND → GND. Ekranın sinyal girişleri 3,3 V'luktur: 5 V kartta beşi de tampondan geçer (I2C için satılan MOSFET'li çevirici 8 MHz'e yetişmez; ders 3-5). Potansiyometre orta ucu → A0, yan uçları → 5V ve GND¦Display: SCK and SDA (MOSI) → SPI clock and data pins of the board (13 and 11 on an Uno), CS → 5, DC (may be marked A0) → 4, RST → 2, LED → 3.3V, VCC → the voltage printed on the module, GND → GND. The signal inputs of the display want 3.3 V: on a 5 V board all five go through the buffer (the MOSFET shifters sold for I2C are too slow for 8 MHz; lesson 3-5). Middle pin of the potentiometer → A0, outer pins → 5V and GND»
about: «Bütün ekran 40.960 bayttır, Uno'nun RAM'i ise 2048: resmin tamamı bellekte tutulamaz. Her seferinde silip yeniden çizmek de ekranı titretir. Program bunun yerine üç yol kullanır: hiç değişmeyeni bir kez çizer, sayıyı küçük bir tuvalde hazırlayıp tek hamlede basar, grafikte yalnız değişen noktalara dokunur.¦The whole screen takes 40,960 bytes and an Uno has 2048 bytes of RAM, so the picture does not fit into memory. Clearing and redrawing each time would make it flicker. The program uses three ways instead: it draws once what never changes, prepares the number on a small canvas and puts it on the screen in one go, and in the graph it touches only the dots that change.»
try: «Tuvali bırak ve sayıyı doğrudan ekrana yaz: fillRect() ile silip tft.print() kullan, titremeyi gör. Kenarda renkli çizgiler kalıyorsa INITR_BLACKTAB yerine INITR_GREENTAB dene.¦Do without the canvas and write the number straight to the screen: clear with fillRect(), then tft.print(), and see the flicker. If coloured lines stay at the edge, use INITR_GREENTAB instead of INITR_BLACKTAB.»
---
#include <Adafruit_GFX.h>
#include <Adafruit_ST7735.h>
#include <SPI.h>

Adafruit_ST7735 tft(5, 4, 2);  // CS, DC, RST

// «Tuval 1 bitliktir: nokta başına 16 bit yerine yalnız “yazı mı, zemin mi”. 120 x 32 nokta = 480 bayt¦The canvas has 1 bit per dot: just “text or background” instead of 16 bits. 120 x 32 dots = 480 bytes»
GFXcanvas1 «tuval¦canvas»(120, 32);

const int EN = 120, BOY = 80, X0 = 4, Y0 = 72;  // «Grafiğin eni, boyu ve sol üst köşesi¦Width, height and top left corner of the graph»
byte «cubuk¦bar»[EN];  // «Her sütunun ekrandaki boyu¦Height of every column on the screen»

// «Renk 16 bittir: 5 kırmızı, 6 yeşil, 5 mavi. 0 mavi, 128 yeşil, 255 kırmızı¦A colour has 16 bits: 5 red, 6 green, 5 blue. 0 is blue, 128 green, 255 red»
uint16_t «sicakSoguk¦warmth»(byte v) {
  byte r = v < 128 ? 0 : (v - 128) * 2, b = v < 128 ? 255 - v * 2 : 0, g = 255 - r - b;
  return (uint16_t)(r & 0xF8) << 8 | (uint16_t)(g & 0xFC) << 3 | b >> 3;
}

void «sayiYaz¦drawNumber»(int «yuzde¦percent») {
  «tuval¦canvas».fillScreen(0);
  «tuval¦canvas».setCursor(0, 2);
  «tuval¦canvas».print(«yuzde¦percent»);
  «tuval¦canvas».print(" %");
  tft.drawBitmap(X0, 24, «tuval¦canvas».getBuffer(), 120, 32, «sicakSoguk¦warmth»(«yuzde¦percent» * 255L / 100), ST77XX_BLACK);
}

void «sutunCiz¦drawColumn»(byte i, byte «yeni¦now») {
  byte «eski¦before» = «cubuk¦bar»[i];
  int x = X0 + i, «alt¦base» = Y0 + BOY;
  if («yeni¦now» > «eski¦before») {  // «Uzadıysa yalnız ek kısmı boya, her satır kendi renginde.¦Grown: paint only the added part, every line in its own colour.»
    for (byte y = «eski¦before»; y < «yeni¦now»; y++) tft.drawPixel(x, «alt¦base» - 1 - y, «sicakSoguk¦warmth»(y * 255L / BOY));
  } else if («yeni¦now» < «eski¦before») {  // «Kısaldıysa yalnız fazlasını sil.¦Shrunk: wipe only the surplus.»
    tft.drawFastVLine(x, «alt¦base» - «eski¦before», «eski¦before» - «yeni¦now», ST77XX_BLACK);
  }
  «cubuk¦bar»[i] = «yeni¦now»;
}

void setup() {
  Serial.begin(115200);
  tft.initR(INITR_BLACKTAB);
  tft.fillScreen(ST77XX_BLACK);
  tft.setTextColor(ST77XX_WHITE);
  tft.setCursor(X0, 6);
  tft.print("A0");
  tft.drawFastHLine(X0, Y0 + BOY + 1, EN, ST77XX_WHITE);
  «tuval¦canvas».setTextSize(4);  // «Harf başına 24 nokta: “100 %” tam sığar.¦24 dots per letter: “100 %” just fits.»
  «tuval¦canvas».setTextWrap(false);
  Serial.println(«tuval¦canvas».getBuffer() ? "«ekran hazir¦display ready»" : "«tuval icin bellek yetmedi¦not enough memory for the canvas»");
}

void loop() {
  static byte «sutun¦column» = 0;
  static int «sonYuzde¦lastPercent» = -1;
  int «okuma¦reading» = analogRead(A0);

  int «yuzde¦percent» = «okuma¦reading» * 100L / 1023;
  if («yuzde¦percent» != «sonYuzde¦lastPercent») «sayiYaz¦drawNumber»(«sonYuzde¦lastPercent» = «yuzde¦percent»);

  // «Grafik kaymaz, üstünden geçer: 120 sütunu her adımda yeniden çizmek yerine bir tanesi yeter.¦The graph does not scroll but is overwritten: one column per step instead of all 120.»
  «sutunCiz¦drawColumn»(«sutun¦column», «okuma¦reading» * (long)BOY / 1024);
  «sutun¦column» = («sutun¦column» + 1) % EN;
  tft.drawFastVLine(X0 + «sutun¦column», Y0, BOY - «cubuk¦bar»[«sutun¦column»], 0x4208);  // «Gri çizgi: şimdi buradayız.¦Grey line: this is where we are.»
  delay(30);
  tft.drawFastVLine(X0 + «sutun¦column», Y0, BOY - «cubuk¦bar»[«sutun¦column»], ST77XX_BLACK);
}
