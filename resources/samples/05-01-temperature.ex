name: «Birim_Test¦Unit_Test»
title: «Sıcaklık ölçümü ve birim test¦Temperature with unit tests»
cat: sensors
boards: avr
parts: «TMP36 sıcaklık algılayıcısı¦TMP36 temperature sensor»
wiring: «Düz yüzü sana bakarken: sol → 5V, orta → A0, sağ → GND¦Flat side towards you: left → 5V, middle → A0, right → GND»
about: «Hesap ayrı bir dosyadadır, bu yüzden kart olmadan sınanabilir.¦The calculation is in its own file, so it can be tested without a board.»
try: «“Simülatör ve testler” panelinde “Tümünü çalıştır” düğmesine bas.¦Press “Run all” in the “Simulator and tests” panel.»
---
#include "«sicaklik¦temperature».h"

void setup() {
  Serial.begin(115200);
}

void loop() {
  Serial.println(«sicaklik¦temperature»(analogRead(A0)));
  delay(1000);
}
--- «sicaklik¦temperature».h
#pragma once
// «TMP36 algılayıcısının 0-1023 arası okumasını Celsius dereceye çevirir (5 V besleme).¦Turns a reading of a TMP36 sensor, 0 to 1023, into degrees Celsius (5 V supply).»
float «sicaklik¦temperature»(int «okuma¦reading»);
--- «sicaklik¦temperature».cpp
#include "«sicaklik¦temperature».h"

float «sicaklik¦temperature»(int «okuma¦reading») {
  float volt = «okuma¦reading» * 5.0 / 1024;
  return (volt - 0.5) * 100;  // «0,5 V = 0 °C, her 10 mV = 1 °C¦0.5 V is 0 degrees, every 10 mV is 1 degree»
}
--- tests/«sicaklik_testi¦temperature_test»/«sicaklik_testi¦temperature_test».ino
#include "pinmira_test.h"
#include "«sicaklik¦temperature».h"

TEST(«yarim_volt_sifir_derecedir¦half_a_volt_is_zero_degrees») {
  CHECK_NEAR(«sicaklik¦temperature»(102), 0.0, 0.5);
}

TEST(«oda_sicakligi¦room_temperature») {
  CHECK_NEAR(«sicaklik¦temperature»(154), 25.0, 0.5);
}

void setup() {
  Serial.begin(115200);
  pinmira::run();
}

void loop() {}
