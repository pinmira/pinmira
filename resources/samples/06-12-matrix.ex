name: «LED_Matris_Gulen_Yuz¦LED_Matrix_Smiley»
title: «LED matriste gülen yüz (MAX7219)¦Smiley on an LED matrix (MAX7219)»
cat: display
parts: «MAX7219'lu 8×8 LED matris modülü¦8×8 LED matrix module with MAX7219»
wiring: «VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13. Resim yan ya da baş aşağı çıkarsa modülü çevir.¦VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13. If the picture is sideways or upside down, turn the module.»
about: «MAX7219 resmi bir kez alır ve 64 LED'i kendisi tazeler; kartın işi biter. Çipe her defasında iki bayt gider: hangi yazmaç, hangi değer. 1-8 numaralı yazmaçlar satırlardır.¦The MAX7219 takes the picture once and refreshes the 64 LEDs itself, so the board is free. Two bytes go to the chip each time: which register and which value. Registers 1 to 8 are the rows.»
try: «Ağzın satırlarını değiştirip şaşkın bir yüz yap. Resim aynadaki gibi tersse ikinci shiftOut satırında LSBFIRST yaz.¦Change the rows of the mouth to make a surprised face. If the picture is mirrored, write LSBFIRST in the second shiftOut line.»
---
const int DIN = 11, CS_PIN = 10, CLK = 13;

// «Resim kodun içinde görünür: 1 yanan, 0 sönük nokta.¦You can see the picture in the code: 1 is a lit dot, 0 a dark one.»
const byte «GULEN¦SMILE»[8] = {
  0b00111100,
  0b01000010,
  0b10100101,
  0b10000001,
  0b10100101,
  0b10011001,
  0b01000010,
  0b00111100,
};
const byte «GOZ_KIRPAN¦WINK»[8] = {
  0b00111100,
  0b01000010,
  0b10100001,
  0b10000001,
  0b10100101,
  0b10011001,
  0b01000010,
  0b00111100,
};

void «gonder¦send»(byte «yazmac¦register_», byte «deger¦value») {
  digitalWrite(CS_PIN, LOW);
  shiftOut(DIN, CLK, MSBFIRST, «yazmac¦register_»);
  shiftOut(DIN, CLK, MSBFIRST, «deger¦value»);
  digitalWrite(CS_PIN, HIGH);  // «16 bit bu anda işlenir.¦The 16 bits take effect now.»
}

void «goster¦show»(const byte «resim¦picture»[8]) {
  for (int r = 0; r < 8; r++) «gonder¦send»(r + 1, «resim¦picture»[r]);
}

void setup() {
  pinMode(DIN, OUTPUT);
  pinMode(CLK, OUTPUT);
  pinMode(CS_PIN, OUTPUT);
  digitalWrite(CS_PIN, HIGH);
  «gonder¦send»(0x0F, 0);  // «Bütün LED'leri yakan sınama kipini kapat.¦Switch off the test mode that lights all LEDs.»
  «gonder¦send»(0x09, 0);  // «Rakam çözücüyü kapat, bitleri olduğu gibi göster.¦No digit decoder, show the bits as they are.»
  «gonder¦send»(0x0B, 7);  // «Sekiz satırı da kullan.¦Use all eight rows.»
  «gonder¦send»(0x0A, 2);  // «Parlaklık, 0-15¦Brightness, 0 to 15»
  «goster¦show»(«GULEN¦SMILE»);
  «gonder¦send»(0x0C, 1);  // «Çip açılınca uykudadır; uyandır.¦The chip starts asleep; wake it up.»
}

void loop() {
  «goster¦show»(«GULEN¦SMILE»);
  delay(2000);
  «goster¦show»(«GOZ_KIRPAN¦WINK»);  // «Göz kırp.¦Wink.»
  delay(150);
}
