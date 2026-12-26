name: «NTC_Termistor¦NTC_Thermistor»
title: «NTC termistörle sıcaklık¦Temperature with an NTC thermistor»
cat: sensors
boards: avr,pico
parts: «10 kΩ NTC (B = 3950), 10 kΩ direnç¦10 kΩ NTC (B = 3950), 10 kΩ resistor»
wiring: «5V → 10 kΩ → A0 → NTC → GND. Pico'da 5V yerine 3V3 kullan.¦5V → 10 kΩ → A0 → NTC → GND. On a Pico use 3V3 instead of 5V.»
about: «NTC'nin direnci ısındıkça düşer, ama düz bir çizgiyle değil. Program önce gerilim bölücüden direnci, sonra B formülüyle sıcaklığı bulur. Besleme gerilimi sonucu etkilemez, çünkü bölücü de ölçüm de aynı gerilime göredir.¦The resistance of an NTC falls as it gets warmer, but not in a straight line. The program first finds the resistance from the voltage divider, then the temperature with the B formula. The supply voltage does not matter, because divider and measurement both depend on the same voltage.»
try: «NTC'yi iki parmağınla tut ve grafiği aç. Sonra bir ucunu çıkar: program saçma bir sayı değil, hata yazar.¦Hold the NTC between two fingers and open the plotter. Then pull out one leg: the program reports a fault, not a nonsense number.»
---
const float «R_SABIT¦R_FIXED» = 10000;  // «Bölücüdeki direnç¦Resistor of the divider»
const float R25 = 10000, B = 3950;      // «NTC'nin 25 °C'deki direnci ve B değeri: ürün sayfasında yazar.¦Resistance of the NTC at 25 °C and its B value: see the product page.»
const float KELVIN = 273.15;

// «0-1023 arası ortalama okumadan sıcaklık¦Temperature from an average reading, 0 to 1023»
float «sicaklik¦temperature»(float «okuma¦reading») {
  float r = «R_SABIT¦R_FIXED» * «okuma¦reading» / (1024 - «okuma¦reading»);
  return 1 / (1 / (25 + KELVIN) + log(r / R25) / B) - KELVIN;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  long «toplam¦sum» = 0;
  for (int i = 0; i < 16; i++) «toplam¦sum» += analogRead(A0);  // «Ortalama, küçük titremeleri yok eder.¦The average removes small jitter.»
  float «okuma¦reading» = «toplam¦sum» / 16.0;

  if («okuma¦reading» > 1015) {
    Serial.println("«NTC kopuk ya da bagli degil¦NTC broken or not connected»");
  } else if («okuma¦reading» < 8) {
    Serial.println("«NTC kisa devre ya da 5V baglantisi yok¦NTC shorted or 5V not connected»");
  } else {
    Serial.print("«derece¦degrees»:");
    Serial.println(«sicaklik¦temperature»(«okuma¦reading»), 1);
  }
  delay(500);
}
