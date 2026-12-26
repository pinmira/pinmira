name: «Kayan_Yazi¦Running_Text»
title: «LED matriste kayan yazı¦Running text on an LED matrix»
cat: display
parts: «MAX7219'lu 8×8 LED matris modülü¦8×8 LED matrix module with MAX7219»
wiring: «VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13¦VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13»
about: «Yazı uzun bir sütun şerididir, matris de onun sekiz sütununu gösteren bir pencere. Pencere her adımda bir sütun ilerler. Harfler ayrı bir dosyada, beşer sütun olarak durur.¦The text is a long strip of columns, and the matrix is a window that shows eight of them. With every step the window moves one column on. The letters are in a file of their own, five columns each.»
try: «Monitörden kendi yazını gönder (en çok 40 harf). Sonra harfler.h dosyasına bir kalp ekle.¦Send your own text from the monitor (40 letters at most). Then add a heart to the file letters.h.»
---
#include "«harfler¦letters».h"

const int DIN = 11, CS_PIN = 10, CLK = 13;
const unsigned long «ADIM¦STEP» = 70;  // «Bir sütun kaç ms sürer¦How many ms one column takes»
char «yazi¦text»[41] = "«MERHABA!¦HELLO!»";
int x = -8;  // «Pencerenin sol kenarı; eksiyken yazı daha sağdan giriyor.¦Left edge of the window; while negative, the text is still coming in from the right.»

void «gonder¦send»(byte «yazmac¦register_», byte «deger¦value») {
  digitalWrite(CS_PIN, LOW);
  shiftOut(DIN, CLK, MSBFIRST, «yazmac¦register_»);
  shiftOut(DIN, CLK, MSBFIRST, «deger¦value»);
  digitalWrite(CS_PIN, HIGH);
}

// «Şeridin bir sütunu, en alt bit en üst nokta. Her harf 5 sütun + 1 boşluk.¦One column of the strip, lowest bit is the top dot. A letter takes 5 columns + 1 gap.»
byte «sutun¦column»(int c) {
  if (c < 0 || c >= (int)strlen(«yazi¦text») * 6 || c % 6 == 5) return 0;
  return «harfSutunu¦letterColumn»(«yazi¦text»[c / 6], c % 6);
}

void «ciz¦draw»() {
  for (int r = 0; r < 8; r++) {
    byte «satir¦row» = 0;
    for (int c = 0; c < 8; c++) «satir¦row» = («satir¦row» << 1) | bitRead(«sutun¦column»(x + c), r);
    «gonder¦send»(r + 1, «satir¦row»);
  }
}

void «yeniYaziOku¦readNewText»() {
  static char «gelen¦incoming»[sizeof(«yazi¦text»)];
  static byte n = 0;
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (n == 0) continue;
      «gelen¦incoming»[n] = 0;
      strcpy(«yazi¦text», «gelen¦incoming»);
      n = 0;
      x = -8;
      Serial.println(«yazi¦text»);
    } else if (n < sizeof(«gelen¦incoming») - 1) {
      «gelen¦incoming»[n++] = toupper(c);
    }
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(DIN, OUTPUT);
  pinMode(CLK, OUTPUT);
  pinMode(CS_PIN, OUTPUT);
  digitalWrite(CS_PIN, HIGH);
  // «Sınama kapalı, çözücü yok, 8 satır, düşük parlaklık, uyan¦Test off, no decoder, 8 rows, low brightness, wake up»
  const byte «AYAR¦SETTINGS»[][2] = {{0x0F, 0}, {0x09, 0}, {0x0B, 7}, {0x0A, 2}, {0x0C, 1}};
  for (const byte *a : «AYAR¦SETTINGS») «gonder¦send»(a[0], a[1]);
}

void loop() {
  static unsigned long «son¦last» = 0;
  «yeniYaziOku¦readNewText»();
  if (millis() - «son¦last» < «ADIM¦STEP») return;
  «son¦last» = millis();
  «ciz¦draw»();
  if (++x > (int)strlen(«yazi¦text») * 6) x = -8;  // «Yazı soldan çıktı, baştan başla.¦The text has left on the left side; start again.»
}
--- «harfler¦letters».h
#pragma once
#include <Arduino.h>

// «Her harf 5 sütun. En alt bit en üst nokta: 0x7F, yedi noktanın hepsi.¦Five columns per letter. The lowest bit is the top dot: 0x7F is all seven dots.»
const char «HARFLER¦LETTERS»[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?.-";
const byte «SUTUNLAR¦COLUMNS»[][5] PROGMEM = {
  {0x7E, 0x11, 0x11, 0x11, 0x7E}, {0x7F, 0x49, 0x49, 0x49, 0x36}, {0x3E, 0x41, 0x41, 0x41, 0x22}, {0x7F, 0x41, 0x41, 0x41, 0x3E},  // A B C D
  {0x7F, 0x49, 0x49, 0x49, 0x41}, {0x7F, 0x09, 0x09, 0x09, 0x01}, {0x3E, 0x41, 0x49, 0x49, 0x3A}, {0x7F, 0x08, 0x08, 0x08, 0x7F},  // E F G H
  {0x00, 0x41, 0x7F, 0x41, 0x00}, {0x20, 0x40, 0x41, 0x3F, 0x01}, {0x7F, 0x08, 0x14, 0x22, 0x41}, {0x7F, 0x40, 0x40, 0x40, 0x40},  // I J K L
  {0x7F, 0x02, 0x0C, 0x02, 0x7F}, {0x7F, 0x04, 0x08, 0x10, 0x7F}, {0x3E, 0x41, 0x41, 0x41, 0x3E}, {0x7F, 0x09, 0x09, 0x09, 0x06},  // M N O P
  {0x3E, 0x41, 0x51, 0x21, 0x5E}, {0x7F, 0x09, 0x19, 0x29, 0x46}, {0x26, 0x49, 0x49, 0x49, 0x32}, {0x01, 0x01, 0x7F, 0x01, 0x01},  // Q R S T
  {0x3F, 0x40, 0x40, 0x40, 0x3F}, {0x1F, 0x20, 0x40, 0x20, 0x1F}, {0x7F, 0x20, 0x18, 0x20, 0x7F}, {0x63, 0x14, 0x08, 0x14, 0x63},  // U V W X
  {0x07, 0x08, 0x70, 0x08, 0x07}, {0x61, 0x51, 0x49, 0x45, 0x43}, {0x3E, 0x51, 0x49, 0x45, 0x3E}, {0x00, 0x42, 0x7F, 0x40, 0x00},  // Y Z 0 1
  {0x62, 0x51, 0x49, 0x49, 0x46}, {0x22, 0x41, 0x49, 0x49, 0x36}, {0x18, 0x14, 0x12, 0x7F, 0x10}, {0x27, 0x45, 0x45, 0x45, 0x39},  // 2 3 4 5
  {0x3E, 0x49, 0x49, 0x49, 0x32}, {0x01, 0x71, 0x09, 0x05, 0x03}, {0x36, 0x49, 0x49, 0x49, 0x36}, {0x26, 0x49, 0x49, 0x49, 0x3E},  // 6 7 8 9
  {0x00, 0x00, 0x5F, 0x00, 0x00}, {0x02, 0x01, 0x51, 0x09, 0x06}, {0x00, 0x60, 0x60, 0x00, 0x00}, {0x08, 0x08, 0x08, 0x08, 0x08},  // ! ? . -
};

// «Tabloda olmayan harf boşluk olur. Tablo RAM'de yer tutmasın diye programla birlikte durur.¦A letter that is not in the table becomes a space. The table stays with the program, so it takes no RAM.»
inline byte «harfSutunu¦letterColumn»(char «harf¦letter», byte c) {
  const char *p = strchr(«HARFLER¦LETTERS», «harf¦letter»);
  return p && *p ? pgm_read_byte(&«SUTUNLAR¦COLUMNS»[p - «HARFLER¦LETTERS»][c]) : 0;
}
