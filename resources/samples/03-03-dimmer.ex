name: «Isik_Ayari¦Dimmer»
title: «Potansiyometreyle ışık ayarı¦Dim a light with a knob»
cat: analog
parts: «Potansiyometre, LED, 220 Ω direnç¦Potentiometer, LED, 220 Ω resistor»
wiring: «Potansiyometrenin ortası → A0. Pin 9 → direnç → LED → GND¦Middle of the potentiometer → A0. Pin 9 → resistor → LED → GND»
about: «Girişi çıkışa bağlar. Göz karanlıkta küçük farkları çok görür; bu yüzden değerin karesi alınınca ayar daha doğal hissedilir.¦Connects an input to an output. The eye sees small differences well in the dark, so squaring the value makes the knob feel more natural.»
try: «Kare alan satırı kaldır, düğmenin ilk çeyreğinde ışığın ne kadar hızlı arttığını gör.¦Remove the squaring and see how fast the light rises in the first quarter of the knob.»
---
const int LED = 9;

void setup() {
  pinMode(LED, OUTPUT);
}

void loop() {
  long x = analogRead(A0);      // 0 ... 1023
  long y = x * x / 1023;        // «Kare alındı, aralık aynı kaldı.¦Squared, same range.»
  analogWrite(LED, y / 4);      // 0 ... 255
  delay(10);
}
