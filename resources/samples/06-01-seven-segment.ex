name: «Yedi_Parca_Gosterge¦Seven_Segment»
title: «Yedi parçalı gösterge¦Seven-segment display»
cat: display
parts: «Ortak katotlu gösterge, 7 adet 220 Ω direnç¦Common-cathode display, 7 resistors of 220 Ω»
wiring: «a-g parçaları → direnç → pin 2-8, ortak uç → GND¦Segments a to g → resistor → pins 2 to 8, common pin → GND»
about: «Her rakam yedi bitlik bir desendir; her bit bir parçayı yakar.¦Every digit is a pattern of seven bits, one for each segment.»
try: «Tabloya A harfi için 0x77 desenini ekle.¦Add the pattern 0x77 for the letter A to the table.»
---
//                       0     1     2     3     4     5     6     7     8     9
const byte «DESEN¦PATTERN»[] = {0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F};

void setup() {
  for (int i = 0; i < 7; i++) pinMode(2 + i, OUTPUT);
}

void «goster¦show»(byte «rakam¦digit») {
  for (int i = 0; i < 7; i++) digitalWrite(2 + i, bitRead(«DESEN¦PATTERN»[«rakam¦digit»], i));
}

void loop() {
  for (byte r = 0; r < 10; r++) {
    «goster¦show»(r);
    delay(700);
  }
}
