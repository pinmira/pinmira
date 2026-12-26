name: «Cip_Sicakligi¦Chip_Temperature»
title: «Çipin kendi sıcaklığı¦Temperature of the chip itself»
cat: pico
boards: pico
about: «RP2040'ın içinde bir sıcaklık algılayıcısı vardır; parça gerekmez. Odayı değil çipi ölçer ve besleme gerilimindeki %1 sapma sonucu yaklaşık 4 °C kaydırır. Bu yüzden program bir kez gerçek bir termometreyle ayarlanır.¦The RP2040 has a temperature sensor inside, so no parts are needed. It measures the chip, not the room, and a supply that is off by 1 % moves the result by about 4 °C. That is why the program is adjusted once with a real thermometer.»
try: «Kartı bir saat boşta bırak, termometredeki değeri monitörden gönder (örneğin 23.5). Sonra parmağını çipe koy ve farkı izle.¦Leave the board idle for an hour, then send the reading of a thermometer from the monitor, 23.5 for example. Then put a finger on the chip and watch the difference.»
---
float «duzeltme¦offset» = 0, «enAz¦lowest» = 1000, «enCok¦highest» = -1000;

float «ham¦rawTemperature»() {
  float t = 0;
  for (int i = 0; i < 50; i++) t += analogReadTemp(3.3);  // «Tek ölçümün adımı yaklaşık yarım derecedir; ortalama inceltir.¦One step of a single reading is about half a degree; the mean is finer.»
  return t / 50;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  float t = «ham¦rawTemperature»();
  if (t < -40 || t > 125) {
    Serial.println("«anlamsiz deger (simulatorde bu algilayici yoktur)¦impossible value (the simulator has no such sensor)»");
    delay(2000);
    return;
  }
  if (Serial.available()) {
    float «gercek¦real» = Serial.parseFloat();
    while (Serial.available()) Serial.read();
    if («gercek¦real» > 0) {
      «duzeltme¦offset» = «gercek¦real» - t;
      «enAz¦lowest» = 1000;
      «enCok¦highest» = -1000;
      Serial.printf("«duzeltme¦offset» %+.1f C\n", «duzeltme¦offset»);  // «Kalıcı olsun istersen bu sayıyı koda yaz.¦Write this number into the code to keep it.»
    }
  }
  t += «duzeltme¦offset»;
  «enAz¦lowest» = min(«enAz¦lowest», t);
  «enCok¦highest» = max(«enCok¦highest», t);
  Serial.printf("«cip:%.1f en_az:%.1f en_cok:%.1f¦chip:%.1f lowest:%.1f highest:%.1f»\n", t, «enAz¦lowest», «enCok¦highest»);
  delay(1000);
}
