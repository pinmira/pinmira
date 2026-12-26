name: «Seri_Yazdirma¦Serial_Print»
title: «Bilgisayara yazdır¦Print to the computer»
cat: basics
about: «Kart, seri port üzerinden yazı ve sayı gönderir. Programın içinde ne olduğunu görmenin en kolay yoludur.¦The board sends text and numbers over the serial port. It is the easiest way to see what happens inside a program.»
try: «Sayının onaltılık yazımı için println(sayi, HEX) satırını BIN yapıp ikilik yazımı gör.¦Change HEX to BIN to see the number in binary.»
---
int «sayi¦number» = 0;

void setup() {
  Serial.begin(115200);  // «Monitörde de 115200 seçili olmalı.¦The monitor must use 115200 as well.»
  Serial.println("«Merhaba!¦Hello!»");
}

void loop() {
  Serial.print("«sayi¦number» = ");  // «print satırı bitirmez, println bitirir.¦print stays on the line, println ends it.»
  Serial.print(«sayi¦number»);
  Serial.print("  HEX ");
  Serial.println(«sayi¦number», HEX);
  «sayi¦number»++;
  delay(500);
}
