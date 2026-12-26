name: «I2C_Tarama¦I2C_Scan»
title: «I2C cihazlarını bul¦Find I2C devices»
cat: sensors
parts: «I2C kullanan herhangi bir modül¦Any module that uses I2C»
wiring: «SDA → SDA, SCL → SCL, VCC, GND. Uno'da SDA A4, SCL A5'tir.¦SDA → SDA, SCL → SCL, VCC, GND. On an Uno, SDA is A4 and SCL is A5.»
about: «Bütün adresleri dener ve cevap verenleri yazar. Ekran ya da algılayıcı çalışmıyorsa ilk bakılacak şey budur.¦Tries every address and lists the devices that answer. The first thing to check when a display or sensor does not work.»
try: «Sık görülenler: 0x3C ekran, 0x68 saat ya da ivmeölçer, 0x76 basınç algılayıcısı.¦Common ones: 0x3C display, 0x68 clock or motion sensor, 0x76 pressure sensor.»
---
#include <Wire.h>

void setup() {
  Serial.begin(115200);
  Wire.begin();
}

void loop() {
  int «bulunan¦found» = 0;
  for (byte «adres¦address» = 1; «adres¦address» < 127; «adres¦address»++) {
    Wire.beginTransmission(«adres¦address»);
    if (Wire.endTransmission() == 0) {
      Serial.print("0x");
      if («adres¦address» < 16) Serial.print('0');
      Serial.println(«adres¦address», HEX);
      «bulunan¦found»++;
    }
  }
  if (!«bulunan¦found») Serial.println("«Cihaz yok: SDA, SCL ve beslemeyi kontrol et.¦No device: check SDA, SCL and power.»");
  Serial.println("---");
  delay(3000);
}
