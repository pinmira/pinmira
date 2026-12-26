name: «Yumusak_Yanma¦Fade»
title: «LED parlaklığı (PWM)¦LED brightness (PWM)»
cat: basics
parts: «LED, 220 Ω direnç¦LED, 220 Ω resistor»
wiring: «Pin 9 → direnç → LED'in uzun ayağı; kısa ayak → GND¦Pin 9 → resistor → long leg of the LED; short leg → GND»
about: «analogWrite pini çok hızlı açıp kapatır. Açık kalma süresi uzadıkça LED daha parlak görünür. Buna PWM denir.¦analogWrite switches the pin on and off very fast. The longer it stays on, the brighter the LED looks. This is called PWM.»
try: «Simülatörde hızı ×0.1 yap ve D9 pininin yarı parlak hâlini izle.¦Set the simulator to ×0.1 and watch pin D9 at half brightness.»
---
const int LED = 9;  // «PWM yapabilen bir pin olmalı.¦Must be a pin that can do PWM.»

void setup() {
  pinMode(LED, OUTPUT);
}

void loop() {
  for (int i = 0; i <= 255; i += 5) {
    analogWrite(LED, i);
    delay(20);
  }
  for (int i = 255; i >= 0; i -= 5) {
    analogWrite(LED, i);
    delay(20);
  }
}
