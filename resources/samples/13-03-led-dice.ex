name: «LED_Zar¦LED_Dice»
title: «Yedi LED'li elektronik zar¦Electronic dice with seven LEDs»
cat: games
parts: «7 LED, 7 adet 470 Ω direnç, düğme¦7 LEDs, 7 resistors of 470 Ω, button»
wiring: «LED'leri zarın noktaları gibi diz. Pin 8 → ortadaki; pin 9 → sol üst ve sağ alt; pin 10 → sağ üst ve sol alt; pin 11 → sol orta ve sağ orta. Her LED'in kendi direnci var, diğer uçları GND. Pin 2 → düğme → GND¦Arrange the LEDs like the dots of a die. Pin 8 → centre; pin 9 → top left and bottom right; pin 10 → top right and bottom left; pin 11 → middle left and middle right. Each LED has its own resistor; other ends to GND. Pin 2 → button → GND»
about: «Zarda ortadaki dışında noktalar hep ikişer ikişer yanar, bu yüzden yedi LED için dört pin yeter. Düğme basılıyken sayı saniyede binlerce kez değişir; bıraktığın an şansını belirler, random() gerekmez.¦Except for the centre, the dots of a die always light up in pairs, so four pins are enough for seven LEDs. While the button is held, the number changes thousands of times a second; the moment you let go decides your luck, without random().»
try: «Aynı anda bırakmaya çalışarak hep 6 atmayı dene. Sonra altıncı satırı değiştirip zarda olmayan bir şekil çiz.¦Try to throw a 6 every time by letting go at the same moment. Then change the sixth line and draw a shape no die has.»
---
const int «ILK¦FIRST» = 8, «DUGME¦BUTTON» = 2;

// «Bitler sağdan sola: pin 8 orta, pin 9 çapraz, pin 10 öteki çapraz, pin 11 orta sıra¦Bits from right to left: pin 8 centre, pin 9 diagonal, pin 10 other diagonal, pin 11 middle row»
const byte «YUZ¦FACE»[6] = {
  0b0001,  // 1
  0b0010,  // 2
  0b0011,  // 3
  0b0110,  // 4
  0b0111,  // 5
  0b1110,  // 6
};

void «goster¦show»(byte «desen¦pattern») {
  for (int i = 0; i < 4; i++) digitalWrite(«ILK¦FIRST» + i, bitRead(«desen¦pattern», i));
}

void setup() {
  for (int i = 0; i < 4; i++) pinMode(«ILK¦FIRST» + i, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  static byte «zar¦dice» = 0;
  if (digitalRead(«DUGME¦BUTTON») == HIGH) return;

  while (digitalRead(«DUGME¦BUTTON») == LOW) {
    «zar¦dice» = («zar¦dice» + 1) % 6;
    «goster¦show»(«YUZ¦FACE»[«zar¦dice»]);  // «O kadar hızlı ki bütün LED'ler yarı parlak görünür.¦So fast that all LEDs look half bright.»
  }

  // «Gösteri: atılan sayıya ağırlaşarak gelir, sonuç değişmez.¦Just for show: it slows down towards the number that was thrown.»
  for (int i = 6; i >= 0; i--) {
    «goster¦show»(«YUZ¦FACE»[(«zar¦dice» + 6 - i) % 6]);
    if (i) delay(300 / i);
  }
  Serial.println(«zar¦dice» + 1);
}
