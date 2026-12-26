name: «Tek_Hatta_Cok_Sicaklik¦Many_Sensors_One_Wire»
title: «Tek pinde birçok termometre (DS18B20)¦Many thermometers on one pin (DS18B20)»
cat: sensors
lib: OneWire, DallasTemperature
parts: «Bir ya da daha çok DS18B20, 4,7 kΩ direnç¦One or more DS18B20, 4.7 kΩ resistor»
wiring: «Bütün algılayıcıların VDD ucu → 5V, GND ucu → GND, DQ ucu → pin 4. Hepsi için tek direnç: pin 4 ile 5V arasına.¦VDD of all sensors → 5V, GND → GND, DQ → pin 4. One resistor for all of them, between pin 4 and 5V.»
about: «Her DS18B20'nin fabrikada verilmiş, değişmeyen bir adresi vardır; bu yüzden hepsi aynı kabloyu paylaşabilir. “Ölç” komutu hepsine birden gider, cevaplar adresle tek tek istenir.¦Every DS18B20 has a fixed address from the factory, so all of them can share one wire. The command to measure goes to all at once; the answers are then asked for one by one, by address.»
try: «Algılayıcılardan birini avucuna al. Isınan adresi kablonun üstüne yaz; artık hangisi olduğunu bilirsin.¦Hold one of the sensors in your hand. Write the address that gets warmer on its cable, and you know which one it is.»
---
#include <DallasTemperature.h>
#include <OneWire.h>

OneWire «hat¦wire»(4);
DallasTemperature «algilayicilar¦sensors»(&«hat¦wire»);

void «adresYaz¦printAddress»(const byte *«adres¦address») {
  for (byte i = 0; i < 8; i++) {
    if («adres¦address»[i] < 16) Serial.print('0');
    Serial.print(«adres¦address»[i], HEX);
  }
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  «algilayicilar¦sensors».begin();  // «Hattı her turda yeniden tarar; sonradan takılan da bulunur.¦Searches the wire every time, so a sensor added later is found too.»
  byte «adet¦count» = «algilayicilar¦sensors».getDeviceCount();
  if («adet¦count» == 0) {
    Serial.println("«Algilayici yok: DQ kablosunu ve 4,7 kohm direnci kontrol et¦No sensor: check the DQ wire and the 4.7 kohm resistor»");
    delay(2000);
    return;
  }

  // «Hepsi aynı anda ölçer: bir tane de olsa on tane de olsa en çok 0,75 saniye sürer.¦All measure at the same time: 0.75 seconds at most, for one sensor or for ten.»
  «algilayicilar¦sensors».requestTemperatures();

  for (byte i = 0; i < «adet¦count»; i++) {
    DeviceAddress «adres¦address»;
    if (!«algilayicilar¦sensors».getAddress(«adres¦address», i)) continue;
    float «derece¦degrees» = «algilayicilar¦sensors».getTempC(«adres¦address»);
    «adresYaz¦printAddress»(«adres¦address»);
    Serial.print(": ");
    if («derece¦degrees» == DEVICE_DISCONNECTED_C) Serial.println("«okunamadi¦no answer»");
    else Serial.println(«derece¦degrees», 2);
  }
  Serial.println();
  delay(1000);
}
