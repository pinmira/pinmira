name: «Sekiz_Dugme_Testi¦Eight_Buttons_Test»
title: «Sekiz düğmeyi birden süz (birim testli)¦Debounce eight buttons at once (with tests)»
cat: design
parts: «8 düğmeye kadar¦Up to 8 push buttons»
wiring: «Pin 2-9 → düğme → GND, her pine bir tane¦Pins 2 to 9 → button → GND, one for each pin»
about: «Bir baytın sekiz biti sekiz düğmedir; aynı dört işlem hepsini birden süzer, düğme başına sayaç gerekmez. Bit işlemlerinde hata kolay yapılır ve düğmeyle zor bulunur. Süzgeç pinlere dokunmadığı için testler ona istedikleri titreşimi verebilir.¦The eight bits of a byte are eight buttons; the same four operations filter all of them, without a counter for each one. Mistakes in bit operations are easy to make and hard to find with real buttons. The filter does not touch the pins, so the tests can feed it any bounce they like.»
try: «“Simülatör ve testler” panelinde testleri çalıştır. Sonra .cpp dosyasındaki ilk iki satırın yerini değiştir ve hangi testin yakaladığına bak.¦Run the tests in the “Simulator and tests” panel. Then swap the first two lines in the .cpp file and see which test catches it.»
---
#include "«suzgec¦debounce».h"

const int «ILK¦FIRST» = 2;
«Suzgec¦Debounce» «suzgec¦debounce»;

void setup() {
  for (int i = 0; i < 8; i++) pinMode(«ILK¦FIRST» + i, INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  byte «ham¦raw» = 0;
  for (int i = 0; i < 8; i++) bitWrite(«ham¦raw», i, digitalRead(«ILK¦FIRST» + i) == LOW);

  byte «yeni¦pressed» = «suzgec¦debounce».«guncelle¦update»(«ham¦raw»);
  for (int i = 0; i < 8; i++) {
    if (!bitRead(«yeni¦pressed», i)) continue;
    Serial.print("«dugme¦button» ");
    Serial.println(i + 1);
  }
  delay(5);  // «Dört aynı okuma: 20 ms¦Four equal readings: 20 ms»
}
--- «suzgec¦debounce».h
#pragma once
#include <Arduino.h>

// «Sekiz düğmeyi birden süzer. Bir bit, arka arkaya dört kez farklı okununca değişir.¦Debounces eight buttons at once. A bit changes after four different readings in a row.»
class «Suzgec¦Debounce» {
 public:
  byte «guncelle¦update»(byte «ham¦raw»);                 // «Tam şimdi basılanları verir. Düzenli aralıkla çağır.¦Returns those pressed just now. Call it at a steady pace.»
  byte «basili¦down»() const { return «_durum¦_state»; }  // «Şu an basılı olanlar¦Those that are down at the moment»

 private:
  byte «_durum¦_state» = 0;
  byte «_yuksek¦_high» = 0, «_dusuk¦_low» = 0;  // «Her düğmeye 2 bitlik bir sayaç, bitleri iki bayta dağılmış¦A 2-bit counter for each button, its bits spread over two bytes»
};
--- «suzgec¦debounce».cpp
#include "«suzgec¦debounce».h"

byte «Suzgec¦Debounce»::«guncelle¦update»(byte «ham¦raw») {
  byte «farkli¦different» = «ham¦raw» ^ «_durum¦_state»;
  // «Farklı okunan düğmelerde 00 → 01 → 10 → 11 → 00 say, diğerlerini sıfırla.¦Count 00 → 01 → 10 → 11 → 00 where the reading differs, clear the others.»
  «_yuksek¦_high» = («_yuksek¦_high» ^ «_dusuk¦_low») & «farkli¦different»;
  «_dusuk¦_low» = ~«_dusuk¦_low» & «farkli¦different»;
  byte «degisen¦changed» = «farkli¦different» & ~(«_yuksek¦_high» | «_dusuk¦_low»);  // «Dördüncü kez: sayaç başa döndü.¦The fourth time: the counter is back at the start.»
  «_durum¦_state» ^= «degisen¦changed»;
  return «degisen¦changed» & «_durum¦_state»;
}
--- tests/«suzgec_testi¦debounce_test»/«suzgec_testi¦debounce_test».ino
#include "pinmira_test.h"
#include "«suzgec¦debounce».h"

// «Okumaları sırayla verir, bildirilen basışları biriktirir.¦Feeds the readings one by one and collects the presses that were reported.»
byte «ver¦feed»(«Suzgec¦Debounce» &s, const byte *«okuma¦readings», int n) {
  byte «basilan¦pressed» = 0;
  for (int i = 0; i < n; i++) «basilan¦pressed» |= s.«guncelle¦update»(«okuma¦readings»[i]);
  return «basilan¦pressed»;
}

TEST(«dorduncu_okumada_basilir¦pressed_at_the_fourth_reading») {
  «Suzgec¦Debounce» s;
  for (int i = 0; i < 3; i++) CHECK_EQ(s.«guncelle¦update»(1), 0);
  CHECK_EQ(s.«guncelle¦update»(1), 1);
  CHECK_EQ(s.«basili¦down»(), 1);
}

TEST(«basis_yalniz_bir_kez_bildirilir¦a_press_is_reported_only_once») {
  «Suzgec¦Debounce» s;
  int «kez¦times» = 0;
  for (int i = 0; i < 50; i++) «kez¦times» += s.«guncelle¦update»(1);
  CHECK_EQ(«kez¦times», 1);
}

TEST(«titresim_sayilmaz¦bounce_does_not_count») {
  «Suzgec¦Debounce» s;
  const byte «OKUMA¦READINGS»[] = {1, 0, 1, 1, 0, 1, 1, 1, 0, 1, 0};  // «Hiç dört 1 yan yana gelmez.¦Never four 1s in a row.»
  CHECK_EQ(«ver¦feed»(s, «OKUMA¦READINGS», sizeof(«OKUMA¦READINGS»)), 0);
  CHECK_EQ(s.«basili¦down»(), 0);
}

TEST(«birakma_bildirilmez_ama_gorulur¦release_is_not_reported_but_seen») {
  «Suzgec¦Debounce» s;
  for (int i = 0; i < 4; i++) s.«guncelle¦update»(1);
  for (int i = 0; i < 4; i++) CHECK_EQ(s.«guncelle¦update»(0), 0);
  CHECK_EQ(s.«basili¦down»(), 0);
}

TEST(«dugmeler_birbirini_etkilemez¦buttons_do_not_affect_each_other») {
  «Suzgec¦Debounce» s;
  // «8. düğme basılı tutulurken 1. düğme titrer.¦Button 8 is held while button 1 bounces.»
  const byte «OKUMA¦READINGS»[] = {0x80, 0x81, 0x80, 0x81, 0x81, 0x80};
  CHECK_EQ(«ver¦feed»(s, «OKUMA¦READINGS», sizeof(«OKUMA¦READINGS»)), 0x80);
  CHECK_EQ(s.«basili¦down»(), 0x80);
}

TEST(«sekizi_birden_calisir¦all_eight_work_together») {
  «Suzgec¦Debounce» s;
  for (int i = 0; i < 3; i++) s.«guncelle¦update»(0xFF);
  CHECK_EQ(s.«guncelle¦update»(0xFF), 0xFF);
}

void setup() {
  Serial.begin(115200);
  pinmira::run();
}

void loop() {}
