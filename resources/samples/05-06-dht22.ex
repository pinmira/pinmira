name: «Nem_ve_Ciy_Noktasi¦Humidity_and_Dew_Point»
title: «Nem ve çiy noktası (DHT22)¦Humidity and dew point (DHT22)»
cat: sensors
lib: DHT sensor library
parts: «DHT22 (AM2302) algılayıcı, 10 kΩ direnç¦DHT22 (AM2302) sensor, 10 kΩ resistor»
wiring: «Bacak 1 → 5V, bacak 2 → pin 7, bacak 4 → GND, bacak 3 boş. Direnç bacak 1 ile 2 arasında. 3,3 V kartta 5V yerine 3,3V kullan.¦Leg 1 → 5V, leg 2 → pin 7, leg 4 → GND, leg 3 stays free. Resistor between legs 1 and 2. On a 3.3 V board use 3.3V instead of 5V.»
about: «Çiy noktası, havadaki suyun damlaya dönmeye başladığı sıcaklıktır. Cam ya da duvar bundan soğuksa ıslanır; nem yüzdesi tek başına bunu söylemez.¦The dew point is the temperature at which the water in the air turns into drops. A window or wall colder than that gets wet; the humidity in percent alone does not tell you this.»
try: «Algılayıcıya yavaşça hohla: nemle birlikte çiy noktası da yükselir.¦Breathe on the sensor: the dew point rises together with the humidity.»
---
#include <DHT.h>

DHT dht(7, DHT22);

// «Magnus formülü, -45 ile 60 °C arasında geçerlidir.¦Magnus formula, good from -45 to 60 °C.»
float «ciyNoktasi¦dewPoint»(float «sicaklik¦temperature», float «nem¦humidity») {
  const float A = 17.62, B = 243.12;
  float g = log(«nem¦humidity» / 100) + A * «sicaklik¦temperature» / (B + «sicaklik¦temperature»);
  return B * g / (A - g);
}

void setup() {
  Serial.begin(115200);
  dht.begin();
}

void loop() {
  delay(2000);  // «DHT22 iki saniyeden sık ölçemez.¦A DHT22 cannot measure more often than every two seconds.»
  float «nem¦humidity» = dht.readHumidity();
  float «sicaklik¦temperature» = dht.readTemperature();

  // «Cevap gelmezse sonuç NaN olur (sayı değil). NaN ile hesap yapma, önce sına.¦Without an answer the result is NaN (not a number). Test for it before you calculate.»
  if (isnan(«nem¦humidity») || isnan(«sicaklik¦temperature») || «nem¦humidity» <= 0) {
    Serial.println("«DHT22 cevap vermiyor: kablolari ve direnci kontrol et¦DHT22 does not answer: check the wires and the resistor»");
    return;
  }

  Serial.print("«sicaklik¦temperature»:");
  Serial.print(«sicaklik¦temperature», 1);
  Serial.print(" «nem¦humidity»:");
  Serial.print(«nem¦humidity», 1);
  Serial.print(" «ciy_noktasi¦dew_point»:");
  Serial.println(«ciyNoktasi¦dewPoint»(«sicaklik¦temperature», «nem¦humidity»), 1);
}
