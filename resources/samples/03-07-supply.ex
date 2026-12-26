name: «Besleme_Olcumu¦Supply_Voltage»
title: «Kart kendi beslemesini ölçsün¦Let the board measure its own supply»
cat: analog
boards: uno
about: «analogRead normalde her şeyi beslemeyle karşılaştırır. Burada tersi yapılır: çipin içindeki sabit 1,1 V ölçülür ve beslemenin kaç volt olduğu hesaplanır. Hiç parça gerekmez.¦analogRead normally compares everything with the supply. Here it is turned around: the fixed 1.1 V inside the chip is measured and the supply worked out from it. No parts are needed.»
try: «Kartı başka bir USB girişine tak ve farkı gör. Simülatörde besleme her zaman 5 V'tur.¦Plug the board into another USB port and see the difference. In the simulator the supply is always 5 V.»
---
const long «IC_REFERANS¦INTERNAL_MV» = 1100;  // «mV; çipe göre 1000-1200 olabilir, ölçü aletiyle düzelt.¦mV; 1000 to 1200 depending on the chip, correct it with a multimeter.»

long «beslemeMv¦supplyMv»() {
  ADMUX = _BV(REFS0) | 0x0E;  // «Referans: besleme. Giriş: 1,1 V¦Reference: the supply. Input: the 1.1 V»
  delay(2);                   // «Yeni giriş otursun.¦Let the new input settle.»
  long «toplam¦sum» = 0;
  for (byte i = 0; i < 8; i++) {
    ADCSRA |= _BV(ADSC);
    while (ADCSRA & _BV(ADSC)) {}  // «Ölçüm bitince çip bu biti siler.¦The chip clears this bit when it has finished.»
    «toplam¦sum» += ADC;
  }
  return «IC_REFERANS¦INTERNAL_MV» * 1024 * 8 / «toplam¦sum»;  // ADC = 1100 * 1024 / «besleme¦supply»
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  long «besleme¦supply» = «beslemeMv¦supplyMv»();
  // «Artık A0 da doğru volta çevrilebilir: 5.0 varsaymak gerekmez.¦Now A0 can be turned into true volts as well, without assuming 5.0.»
  long a0 = analogRead(A0) * «besleme¦supply» / 1024;
  Serial.print("«besleme¦supply»_mV:");
  Serial.print(«besleme¦supply»);
  Serial.print(" A0_mV:");
  Serial.println(a0);
  if («besleme¦supply» < 4500) Serial.println("«dusuk besleme¦low supply»");
  delay(500);
}
