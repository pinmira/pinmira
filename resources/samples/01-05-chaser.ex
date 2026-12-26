name: «Yuruyen_Isik¦Running_Light»
title: «Yürüyen ışık (dizi ve döngü)¦Running light (array and loop)»
cat: basics
parts: «6 LED, 6 adet 220 Ω direnç¦6 LEDs, 6 resistors of 220 Ω»
wiring: «Her LED: pin 2-7 → direnç → LED → GND¦Each LED: pin 2 to 7 → resistor → LED → GND»
about: «Aynı işi altı pin için altı kez yazmak yerine pinler bir diziye konur ve döngü hepsini gezer.¦Instead of writing the same thing six times, the pins go into an array and a loop visits them all.»
try: «Dizideki sırayı değiştir; ışık yeni sırayla yürür, kodun geri kalanı aynı kalır.¦Change the order in the array: the light follows it and the rest of the code stays the same.»
---
const int LEDS[] = {2, 3, 4, 5, 6, 7};
const int «ADET¦COUNT» = sizeof(LEDS) / sizeof(LEDS[0]);  // «Eleman sayısını derleyici hesaplar.¦The compiler counts the elements.»

void setup() {
  for (int i = 0; i < «ADET¦COUNT»; i++) pinMode(LEDS[i], OUTPUT);
}

void «goster¦show»(int «hangi¦which») {
  for (int i = 0; i < «ADET¦COUNT»; i++) digitalWrite(LEDS[i], i == «hangi¦which» ? HIGH : LOW);
  delay(80);
}

void loop() {
  for (int i = 0; i < «ADET¦COUNT»; i++) «goster¦show»(i);
  for (int i = «ADET¦COUNT» - 2; i > 0; i--) «goster¦show»(i);
}
