name: «On_Iki_Bit_Olcum¦Twelve_Bit_Reading»
title: «10 bitten 12 bite: çok ölç, topla¦From 10 to 12 bits: measure more often»
cat: analog
boards: avr
parts: «Potansiyometre ya da algılayıcı¦Potentiometer or sensor»
wiring: «Orta uç → A0, dış uçlar → 5V ve GND¦Middle pin → A0, outer pins → 5V and GND»
about: «Gerilim iki basamağın arasına düşünce, hafif gürültü yüzünden ölçümlerin bir kısmı alttaki, bir kısmı üstteki basamağı verir. 16 ölçümün toplamı bu oranı korur; 4'e bölünce geriye iki bit daha ince bir sonuç kalır.¦When a voltage lies between two steps, a little noise makes some readings land on the lower step and some on the upper one. The sum of 16 readings keeps that ratio, and dividing by 4 leaves a result that is two bits finer.»
try: «Gerçek kartta düğmeyi çok az çevir: 12 bit ara değerleri gösterir. Simülatörde gürültü olmadığı için sonuç hep 4'ün katıdır; yöntem gürültü olmadan işe yaramaz.¦On a real board turn the knob a tiny bit: the 12 bits show values in between. The simulator has no noise, so the result is always a multiple of 4; the method does not work without noise.»
---
int «ince¦fineRead»(int pin) {  // 0 ... 4092
  unsigned int «toplam¦sum» = 0;
  for (byte i = 0; i < 16; i++) «toplam¦sum» += analogRead(pin);  // «En çok 16 × 1023 = 16368: 16 bite sığar.¦At most 16 × 1023 = 16368: fits into 16 bits.»
  return «toplam¦sum» >> 2;  // «Her ek bit için 4 kat ölçüm gerekir: 2 bit = 16 ölçüm¦Each extra bit takes 4 times the readings: 2 bits = 16 readings»
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  int «kaba¦coarse» = analogRead(A0), «hassas¦fine» = «ince¦fineRead»(A0);
  Serial.print("10bit_mV:");
  Serial.print(«kaba¦coarse» * 5000.0 / 1024, 1);  // «Bir basamak 4,9 mV¦One step is 4.9 mV»
  Serial.print(" 12bit_mV:");
  Serial.println(«hassas¦fine» * 5000.0 / 4096, 1);  // «Bir basamak 1,2 mV¦One step is 1.2 mV»
  delay(100);
}
