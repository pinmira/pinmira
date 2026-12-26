name: «Pin_Cogaltma¦Shift_Register»
title: «Üç pinle sekiz çıkış (74HC595)¦Eight outputs from three pins (74HC595)»
cat: display
parts: «74HC595, 8 LED, 8 adet 220 Ω direnç¦74HC595, 8 LEDs, 8 resistors of 220 Ω»
wiring: «DS (14) → pin 11, SHCP (11) → pin 13, STCP (12) → pin 10, OE (13) ve GND (8) → GND, MR (10) ve VCC (16) → 5V¦DS (14) → pin 11, SHCP (11) → pin 13, STCP (12) → pin 10, OE (13) and GND (8) → GND, MR (10) and VCC (16) → 5V»
about: «Bitler tek tek gönderilir, sonra hepsi aynı anda çıkışa alınır. Entegreleri art arda bağlayarak daha çok çıkış elde edilir.¦Bits are sent one by one and then shown all at once. Chain more of these chips for more outputs.»
try: «Desene ~ işareti koy: ~(1 << i). Yanan ve sönen LED'ler yer değiştirir.¦Put a ~ before the pattern, ~(1 << i): on and off change places.»
---
const int «VERI¦DATA» = 11, «SAAT¦CLOCK» = 13, «KILIT¦LATCH» = 10;

void setup() {
  pinMode(«VERI¦DATA», OUTPUT);
  pinMode(«SAAT¦CLOCK», OUTPUT);
  pinMode(«KILIT¦LATCH», OUTPUT);
}

void «yaz¦write8»(byte «desen¦pattern») {
  digitalWrite(«KILIT¦LATCH», LOW);
  shiftOut(«VERI¦DATA», «SAAT¦CLOCK», MSBFIRST, «desen¦pattern»);
  digitalWrite(«KILIT¦LATCH», HIGH);  // «Çıkışlar şimdi değişir.¦The outputs change now.»
}

void loop() {
  for (int i = 0; i < 8; i++) {
    «yaz¦write8»(1 << i);
    delay(120);
  }
}
