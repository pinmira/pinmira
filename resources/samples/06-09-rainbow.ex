name: «Gokkusagi_Serit¦Rainbow_Strip»
title: «Renkli şeritte gökkuşağı (WS2812)¦Rainbow on a colour strip (WS2812)»
cat: display
boards: avr
lib: Adafruit NeoPixel
parts: «8 LED'li WS2812B şerit, 330 Ω direnç, 1000 µF kondansatör, 5 V besleme¦WS2812B strip with 8 LEDs, 330 Ω resistor, 1000 µF capacitor, 5 V supply»
wiring: «Pin 6 → 330 Ω → DIN. Şeridin 5V ucu → ayrı 5 V besleme, kondansatör bu beslemenin + ile - ucu arasında. Şeridin, beslemenin ve kartın GND'leri birleşik.¦Pin 6 → 330 Ω → DIN. 5V of the strip → separate 5 V supply, with the capacitor between its + and -. Connect the GND of strip, supply and board.»
about: «Renk, 0 ile 65535 arasında bir açı gibi düşünülür: kırmızıdan başlar, bütün renklerden geçip kırmızıya döner. Her LED bu çemberde biraz ileridedir; başlangıç noktası kaydıkça gökkuşağı akar.¦Think of the colour as an angle from 0 to 65535: it starts at red, passes all colours and comes back to red. Every LED sits a little further along this circle; as the starting point moves, the rainbow flows.»
try: «PARLAKLIK değerini 255 yaparsan her LED beyazda 60 mA kadar çeker: 8 LED için 0,5 A, 60 LED için 3,6 A. Beslemeni buna göre seç.¦With BRIGHTNESS 255 each LED draws up to 60 mA for white: 0.5 A for 8 LEDs, 3.6 A for 60. Choose your supply to match.»
---
#include <Adafruit_NeoPixel.h>

const int N = 8, «PARLAKLIK¦BRIGHTNESS» = 40;  // «0-255; düşük başlamak göze de beslemeye de iyi gelir.¦0 to 255; starting low is good for your eyes and for the supply.»
Adafruit_NeoPixel «serit¦strip»(N, 6, NEO_GRB + NEO_KHZ800);
uint16_t «baslangic¦start» = 0;  // «65535'ten sonra kendiliğinden 0'a döner: çember böyle kapanır.¦After 65535 it goes back to 0 by itself, which closes the circle.»

void setup() {
  «serit¦strip».begin();
  «serit¦strip».setBrightness(«PARLAKLIK¦BRIGHTNESS»);
}

void loop() {
  for (int i = 0; i < N; i++) {
    uint16_t «renk¦hue» = «baslangic¦start» + i * (65536L / N);
    // «gamma32(), gözün gördüğüne uydurur; yoksa ara renkler soluk kalır.¦gamma32() fits the colour to what the eye sees; without it the colours in between look pale.»
    «serit¦strip».setPixelColor(i, «serit¦strip».gamma32(«serit¦strip».ColorHSV(«renk¦hue»)));
  }
  «serit¦strip».show();
  «baslangic¦start» += 256;  // «256 adımda bir tur¦One turn in 256 steps»
  delay(15);
}
