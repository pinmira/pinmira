name: «Dort_Haneli_Sayac¦Four_Digit_Counter»
title: «Dört haneli gösterge¦Four-digit display»
cat: display
parts: «Ortak katotlu 4 haneli yedi parçalı gösterge, 7 adet 1 kΩ direnç¦Common-cathode 4-digit seven-segment display, 7 resistors of 1 kΩ»
wiring: «a-g parçaları → 1 kΩ → pin 2-8, hanelerin ortak uçları (soldan sağa) → pin 9-12¦Segments a to g → 1 kΩ → pins 2 to 8, common pins of the digits (left to right) → pins 9 to 12»
about: «Dört hane aynı yedi teli paylaşır ve aslında her an yalnız biri yanar. Sıra saniyede 125 kez döndüğü için göz dördünü birden yanıyor sanır. 1 kΩ dirençle parça başına 3 mA, hane pininden en çok 21 mA geçer; pin bunu taşır.¦The four digits share the same seven wires, and only one of them is ever lit. They take turns 125 times a second, so the eye sees all four at once. With 1 kΩ each segment gets 3 mA, so a digit pin carries 21 mA at most, which it can handle.»
try: «SURE değerini 200 yap: hanelerin tek tek yandığını görürsün.¦Set TIME to 200 and you will see the digits light up one by one.»
---
//                       0     1     2     3     4     5     6     7     8     9
const byte «DESEN¦PATTERN»[] = {0x3F, 0x06, 0x5B, 0x4F, 0x66, 0x6D, 0x7D, 0x07, 0x7F, 0x6F};
const int «PARCA¦SEGMENT» = 2, «HANE¦DIGIT» = 9;
const unsigned long «SURE¦TIME» = 2;  // «Bir hanenin yandığı süre, ms¦How long one digit is lit, in ms»

byte «goruntu¦picture»[4];  // «Soldan sağa dört hanenin deseni¦Pattern of the four digits, left to right»
int «sayac¦counter» = 0;

void «sayiyiHazirla¦prepare»(int «sayi¦number») {
  for (int i = 3; i >= 0; i--) {
    // «Baştaki sıfırları gösterme, ama sayı 0 ise bir tane kalsın.¦Hide leading zeros, but keep one when the number is 0.»
    «goruntu¦picture»[i] = «sayi¦number» || i == 3 ? «DESEN¦PATTERN»[«sayi¦number» % 10] : 0;
    «sayi¦number» /= 10;
  }
}

void «siradakiHane¦nextDigit»() {
  static int i = 0;
  digitalWrite(«HANE¦DIGIT» + i, HIGH);  // «Önce eskisini söndür; yoksa yeni desen bir an yanlış hanede görünür.¦First switch off the old one, or the new pattern shows on the wrong digit for a moment.»
  i = (i + 1) % 4;
  for (int s = 0; s < 7; s++) digitalWrite(«PARCA¦SEGMENT» + s, bitRead(«goruntu¦picture»[i], s));
  digitalWrite(«HANE¦DIGIT» + i, LOW);  // «Ortak katot: LOW olan hane yanar.¦Common cathode: the digit that is LOW lights up.»
}

void setup() {
  for (int s = 0; s < 7; s++) pinMode(«PARCA¦SEGMENT» + s, OUTPUT);
  for (int i = 0; i < 4; i++) {
    pinMode(«HANE¦DIGIT» + i, OUTPUT);
    digitalWrite(«HANE¦DIGIT» + i, HIGH);
  }
  «sayiyiHazirla¦prepare»(0);
}

void loop() {
  static unsigned long «sonHane¦lastDigit» = 0, «sonSayi¦lastCount» = 0;
  if (millis() - «sonHane¦lastDigit» >= «SURE¦TIME») {
    «sonHane¦lastDigit» = millis();
    «siradakiHane¦nextDigit»();
  }
  // «Saymak ve göstermek ayrı işlerdir: burada delay() olsaydı üç hane sönük kalırdı.¦Counting and showing are separate jobs: with a delay() here, three digits would stay dark.»
  if (millis() - «sonSayi¦lastCount» >= 100) {
    «sonSayi¦lastCount» = millis();
    «sayac¦counter» = («sayac¦counter» + 1) % 10000;
    «sayiyiHazirla¦prepare»(«sayac¦counter»);
  }
}
