name: «Su_Algilama¦Water_Sensor»
title: «Su algılayıcısını yıpratmadan ölç¦Read a water sensor without wearing it out»
cat: sensors
parts: «Su seviyesi algılayıcısı (S, +, - uçlu)¦Water level sensor (pins S, +, -)»
wiring: «+ → pin 7, S → A0, - → GND. Algılayıcın 20 mA'den çok çekiyorsa pini doğrudan bağlama, transistörle aç.¦+ → pin 7, S → A0, - → GND. If your sensor draws more than 20 mA, do not feed it from the pin; switch it with a transistor.»
about: «Suyun içinden sürekli akım geçerse bakır yollar çözünür ve algılayıcı bozulur. Bu yüzden besleme bir pinden verilir ve yalnız ölçerken, birkaç milisaniye açılır.¦When current flows through water all the time, the copper tracks dissolve and the sensor fails. So a pin supplies the power, and only for the few milliseconds of a measurement.»
try: «Algılayıcıyı suya yavaş yavaş batır, değerleri not et ve iki sınırı kendi algılayıcına göre değiştir.¦Lower the sensor into water step by step, note the values and set the two limits for your own sensor.»
---
const int «BESLEME¦POWER» = 7;
const int «NEMLI¦DAMP» = 100, «ISLAK¦WET» = 300;
const unsigned long «ARALIK¦INTERVAL» = 1000;  // «Bahçede ya da depoda dakikada bir (60000) yeter.¦In a garden or a tank, once a minute (60000) is enough.»

int «olc¦measure»() {
  digitalWrite(«BESLEME¦POWER», HIGH);
  delay(10);  // «Gerilimin oturması için¦Let the voltage settle»
  int «deger¦value» = analogRead(A0);
  digitalWrite(«BESLEME¦POWER», LOW);
  return «deger¦value»;
}

void setup() {
  pinMode(«BESLEME¦POWER», OUTPUT);
  Serial.begin(115200);
}

void loop() {
  int «su¦water» = «olc¦measure»();
  Serial.print(«su¦water»);
  if («su¦water» >= «ISLAK¦WET») Serial.println(" «SU VAR¦WATER»");
  else if («su¦water» >= «NEMLI¦DAMP») Serial.println(" «nemli¦damp»");
  else Serial.println(" «kuru¦dry»");
  delay(«ARALIK¦INTERVAL»);
}
