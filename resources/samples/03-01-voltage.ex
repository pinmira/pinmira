name: «Gerilim_Olcme¦Read_Voltage»
title: «Gerilim ölç¦Measure a voltage»
cat: analog
parts: «Potansiyometre (10 kΩ)¦Potentiometer (10 kΩ)»
wiring: «Orta uç → A0, dış uçlar → 5V (3,3 V kartta 3,3V) ve GND¦Middle pin → A0, outer pins → 5V (3.3V on a 3.3 V board) and GND»
about: «analogRead gerilimi 0 ile 1023 arası bir sayıya çevirir. Besleme gerilimiyle çarpınca volta dönüşür.¦analogRead turns a voltage into a number from 0 to 1023. Multiply by the supply voltage to get volts.»
try: «Simülatörde A0 kaydırıcısını oynat. Kartın 3,3 V ise BESLEME değerini değiştir.¦Move the A0 slider in the simulator. Change SUPPLY if your board runs at 3.3 V.»
---
const float «BESLEME¦SUPPLY» = 5.0;  // «Uno: 5.0, 3,3 V kartlar: 3.3¦Uno: 5.0, 3.3 V boards: 3.3»

void setup() {
  Serial.begin(115200);
}

void loop() {
  int «ham¦raw» = analogRead(A0);
  float volt = «ham¦raw» * «BESLEME¦SUPPLY» / 1023;
  Serial.print("«ham¦raw»:");
  Serial.print(«ham¦raw»);
  Serial.print(" volt:");
  Serial.println(volt, 3);
  delay(100);
}
