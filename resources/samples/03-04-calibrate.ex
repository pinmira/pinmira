name: «Kalibrasyon¦Calibration»
title: «Algılayıcıyı kalibre et¦Calibrate a sensor»
cat: analog
parts: «Işık direnci (LDR), 10 kΩ direnç¦Light sensor (LDR), 10 kΩ resistor»
wiring: «5V (3,3 V kartta 3,3V) → LDR → A0 → 10 kΩ → GND¦5V (3.3V on a 3.3 V board) → LDR → A0 → 10 kΩ → GND»
about: «İlk beş saniyede görülen en küçük ve en büyük değeri öğrenir, sonra ölçümü %0-100 arasına çevirir.¦Learns the smallest and largest value during the first five seconds, then turns every reading into 0 to 100%.»
try: «Açılışta algılayıcıyı önce elinle kapat, sonra ışığa tut. Simülatörde A0'ı uçlara götür.¦At the start, cover the sensor and then hold it to the light. In the simulator, move A0 to both ends.»
---
int «enAz¦lowest» = 1023, «enCok¦highest» = 0;

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  digitalWrite(LED_BUILTIN, HIGH);  // «LED yanarken öğreniyor.¦Learning while the LED is on.»
  while (millis() < 5000) {
    int x = analogRead(A0);
    «enAz¦lowest» = min(«enAz¦lowest», x);
    «enCok¦highest» = max(«enCok¦highest», x);
  }
  digitalWrite(LED_BUILTIN, LOW);
  if («enCok¦highest» - «enAz¦lowest» < 10) {  // «Hiç değişmediyse sıfıra bölmeyi önle.¦Avoid dividing by zero if nothing changed.»
    «enAz¦lowest» = 0;
    «enCok¦highest» = 1023;
  }
}

void loop() {
  int x = analogRead(A0);  // «constrain() içine yazılsaydı Uno üç kez ölçerdi.¦Inside constrain() an Uno would measure three times.»
  x = constrain(x, «enAz¦lowest», «enCok¦highest»);
  Serial.print("«yuzde¦percent»:");
  Serial.println(map(x, «enAz¦lowest», «enCok¦highest», 0, 100));
  delay(50);
}
