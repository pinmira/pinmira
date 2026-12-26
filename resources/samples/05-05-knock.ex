name: «Vurus_Algilama¦Knock»
title: «Vuruşu algıla¦Detect a knock»
cat: sensors
parts: «Piezo disk, 1 MΩ direnç¦Piezo disc, 1 MΩ resistor»
wiring: «Piezo ve direnç birbirine paralel, A0 ile GND arasında¦Piezo and resistor in parallel between A0 and GND»
about: «Vuruş çok kısa bir tepe üretir. Program tepenin en yüksek noktasını bulur ve sönene kadar yenisini saymaz.¦A knock makes a very short peak. The program finds the top of it and counts no other until it has faded.»
try: «ESIK değerini büyüt; yalnız sert vuruşlar sayılır.¦Make LIMIT bigger and only hard knocks count.»
---
const int «ESIK¦LIMIT» = 100;

void setup() {
  Serial.begin(115200);
}

void loop() {
  int x = analogRead(A0);
  if (x < «ESIK¦LIMIT») return;
  int «tepe¦peak» = x;
  unsigned long «bas¦start» = millis();
  while (millis() - «bas¦start» < 10) {
    x = analogRead(A0);  // «max() içine yazılsaydı Uno iki kez ölçer, tepeyi kaçırabilirdi.¦Inside max() an Uno would measure twice and could miss the peak.»
    «tepe¦peak» = max(«tepe¦peak», x);
  }
  Serial.print("«vurus¦knock»: ");
  Serial.println(«tepe¦peak»);
  delay(100);  // «Sönmesini bekle.¦Let it fade.»
}
