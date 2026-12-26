name: «Seviye_Cubugu¦Level_Bar»
title: «Seviye çubuğu¦Level bar»
cat: display
parts: «10 LED, 10 adet 220 Ω direnç, potansiyometre¦10 LEDs, 10 resistors of 220 Ω, potentiometer»
wiring: «Pin 2-11 → direnç → LED → GND, potansiyometrenin ortası → A0¦Pins 2 to 11 → resistor → LED → GND, middle of the potentiometer → A0»
about: «Ölçülen değeri kaç LED'in yanacağına çevirir. Pil ya da ses göstergeleri böyle çalışır.¦Turns a value into the number of lit LEDs. Battery and sound meters work like this.»
try: «En son yanan LED'i bir saniye tutan bir “tepe” göstergesi ekle.¦Add a “peak” that keeps the highest LED on for one second.»
---
const int «ILK¦FIRST» = 2, N = 10;

void setup() {
  for (int i = 0; i < N; i++) pinMode(«ILK¦FIRST» + i, OUTPUT);
}

void loop() {
  int «seviye¦level» = (analogRead(A0) * (long)N + 512) / 1023;  // «Yuvarlanır, 0 ile 10 arası¦Rounded, 0 to 10»
  for (int i = 0; i < N; i++) digitalWrite(«ILK¦FIRST» + i, i < «seviye¦level» ? HIGH : LOW);
  delay(20);
}
