name: «Pil_Olcer¦Battery_Monitor»
title: «Pil ölçer (gerilim bölücü)¦Battery monitor (voltage divider)»
cat: analog
boards: uno
parts: «9 V pil, 100 kΩ ve 10 kΩ direnç¦9 V battery, resistors of 100 kΩ and 10 kΩ»
wiring: «Pil + → 100 kΩ → A0 → 10 kΩ → GND. Pil - → GND¦Battery + → 100 kΩ → A0 → 10 kΩ → GND. Battery - → GND»
about: «İki direnç pil gerilimini 11'e böler, böylece 12,1 V'a kadar ölçülür. Karşılaştırma için 5 V yerine çipin içindeki 1,1 V kullanılır, çünkü 5 V, USB'den USB'ye değişir.¦Two resistors divide the battery voltage by 11, so up to 12.1 V can be measured. It is compared with the 1.1 V inside the chip and not with the 5 V, which differ from one USB port to the next.»
try: «Simülatörde A0'ı 0,5 V ile 1 V arasında gezdir. Gerçekte pili bir ölçü aletiyle ölç ve iki sonuç aynı olana kadar REFERANS değerini düzelt.¦In the simulator move A0 between 0.5 V and 1 V. For real, measure the battery with a multimeter and adjust REFERENCE until both agree.»
---
const float R1 = 100000, R2 = 10000;
const float «REFERANS¦REFERENCE» = 1.1;  // «Çipten çipe 1,0 ile 1,2 V arasında değişir.¦Between 1.0 and 1.2 V, depending on the chip.»
const float «ZAYIF¦LOW_AT» = 7.5, «BITTI¦EMPTY_AT» = 6.5;  // «9 V'luk pil için, volt¦For a 9 V battery, in volts»

void setup() {
  Serial.begin(115200);
  analogReference(INTERNAL);
  for (int i = 0; i < 20; i++) analogRead(A0);  // «Referans değişince ilk ölçümler yanlıştır.¦The first readings after changing the reference are wrong.»
}

void loop() {
  long «toplam¦sum» = 0;
  for (int i = 0; i < 16; i++) «toplam¦sum» += analogRead(A0);
  float «ham¦raw» = «toplam¦sum» / 16.0;
  float volt = «ham¦raw» / 1024 * «REFERANS¦REFERENCE» * (R1 + R2) / R2;

  if («ham¦raw» >= 1023) {  // «Tavana dayandı, gerçek değer bilinmiyor.¦At the upper end; the real value is unknown.»
    Serial.println("«12.1 V'tan fazla, olculemiyor¦above 12.1 V, cannot be measured»");
  } else {
    Serial.print("volt:");
    Serial.print(volt, 2);
    Serial.println(volt < «BITTI¦EMPTY_AT» ? " «bitti¦empty»" : volt < «ZAYIF¦LOW_AT» ? " «zayif¦low»" : " «iyi¦good»");
  }
  delay(500);
}
