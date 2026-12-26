name: «Suzgec_Testi¦Filter_Test»
title: «Birim test: süzgeç¦Unit tests for a filter»
cat: design
parts: «Potansiyometre¦Potentiometer»
wiring: «Uçları 5V (3,3 V kartta 3,3V) ve GND, ortası A0¦Ends to 5V (3.3V on a 3.3 V board) and GND, middle to A0»
about: «Kayan ortalama kolay görünür ama üç yerde sık yanlış yazılır: ilk ölçüm, eski ölçümlerin toplamdan çıkması ve toplamın taşması. Testler tam bu üç yere bakar.¦A moving average looks easy but often goes wrong in three places: the first reading, old readings leaving the sum, and the sum running over. The tests look at exactly these places.»
try: «“Simülatör ve testler” panelinde “Tümünü çalıştır”a bas. Sonra .h dosyasındaki long toplam satırını int yap ve hangi testin kırıldığına bak.¦Press “Run all” in the “Simulator and tests” panel. Then change long sum in the .h file to int and see which test breaks.»
---
#include "«ortalama¦average».h"

«Ortalama¦Average» «ortalama¦average»;

void setup() {
  Serial.begin(115200);
}

void loop() {
  int «ham¦raw» = analogRead(A0);
  Serial.print("«ham¦raw»:");
  Serial.print(«ham¦raw»);
  Serial.print(" «ortalama¦average»:");
  Serial.println(«ortalama¦average».«ekle¦add»(«ham¦raw»));
  delay(50);
}
--- «ortalama¦average».h
#pragma once
#include <Arduino.h>

// «Son N ölçümün ortalaması. 0 ve üstü değerler içindir.¦Mean of the last N readings, for values of 0 and above.»
class «Ortalama¦Average» {
 public:
  static const byte N = 40;
  int «ekle¦add»(int «olcum¦reading»);  // «Yeni ortalamayı döndürür.¦Returns the new mean.»

 private:
  int _«olcumler¦readings»[N];
  byte _«sira¦index» = 0, _«sayi¦count» = 0;
  long _«toplam¦sum» = 0;  // «40 x 1023 = 40920: 16 bitlik int'e sığmaz.¦40 x 1023 = 40920 does not fit into a 16-bit int.»
};
--- «ortalama¦average».cpp
#include "«ortalama¦average».h"

int «Ortalama¦Average»::«ekle¦add»(int «olcum¦reading») {
  if (_«sayi¦count» == N) _«toplam¦sum» -= _«olcumler¦readings»[_«sira¦index»];  // «En eski ölçüm çıkar.¦The oldest reading leaves.»
  else _«sayi¦count»++;
  _«olcumler¦readings»[_«sira¦index»] = «olcum¦reading»;
  _«toplam¦sum» += «olcum¦reading»;
  _«sira¦index» = (_«sira¦index» + 1) % N;
  return (_«toplam¦sum» + _«sayi¦count» / 2) / _«sayi¦count»;  // «Yarım yukarı yuvarlanır.¦Halves are rounded up.»
}
--- tests/«ortalama_testi¦average_test»/«ortalama_testi¦average_test».ino
#include "pinmira_test.h"
#include "«ortalama¦average».h"

int «tekrarla¦repeat»(«Ortalama¦Average» &o, int «deger¦value», int «kez¦times») {
  int «son¦last» = 0;
  while («kez¦times»--) «son¦last» = o.«ekle¦add»(«deger¦value»);
  return «son¦last»;
}

TEST(«ilk_olcum_aynen_cikar¦first_reading_comes_out_unchanged») {
  «Ortalama¦Average» o;
  CHECK_EQ(o.«ekle¦add»(700), 700);
}

TEST(«az_olcumle_de_dogru_boler¦divides_correctly_while_filling») {
  «Ortalama¦Average» o;
  o.«ekle¦add»(1);
  CHECK_EQ(o.«ekle¦add»(2), 2);
  CHECK_EQ(o.«ekle¦add»(9), 4);
}

TEST(«en_buyuk_degerde_tasmaz¦largest_value_does_not_overflow») {
  «Ortalama¦Average» o;
  CHECK_EQ(«tekrarla¦repeat»(o, 1023, 200), 1023);
}

TEST(«eski_olcumler_unutulur¦old_readings_are_forgotten») {
  «Ortalama¦Average» o;
  «tekrarla¦repeat»(o, 1000, 100);
  CHECK(«tekrarla¦repeat»(o, 0, «Ortalama¦Average»::N - 1) > 0);
  CHECK_EQ(«tekrarla¦repeat»(o, 0, 1), 0);
}

TEST(«tek_sicrama_az_etkiler¦one_spike_has_little_effect») {
  «Ortalama¦Average» o;
  «tekrarla¦repeat»(o, 500, 100);
  CHECK_NEAR(o.«ekle¦add»(900), 510, 1);  // 400 / 40 = 10
}

void setup() {
  Serial.begin(115200);
  pinmira::run();
}

void loop() {}
