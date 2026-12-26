name: «Tam_Sayi_Suzgec¦Integer_Filter»
title: «Hedefine varan tam sayı süzgeç¦An integer filter that arrives»
cat: math
parts: «Potansiyometre¦Potentiometer»
wiring: «Potansiyometrenin ortası → A0, uçları 5V (3,3 V kartta 3,3V) ve GND¦Middle of the potentiometer → A0, ends to 5V (3.3V on a 3.3 V board) and GND»
about: «y += (x - y) / 16 basit ve hızlı bir süzgeçtir, ama tam sayılarla hedefe hiç varamaz: fark 16'nın altına inince bölme 0 verir ve değer 15 eksik kalır. Sonucu 16 kat büyük saklamak kaybolan kesri korur; float gerekmez.¦y += (x - y) / 16 is a simple and fast filter, but with whole numbers it never arrives: once the difference is below 16, the division gives 0 and the value stays 15 short. Storing the result 16 times larger keeps the lost fraction, without any float.»
try: «Potansiyometreyi yavaşça çevir ve üç çizgiyi grafikte izle: “eksik” hep geriden gelir ve yanlış yerde durur.¦Turn the knob slowly and watch the three lines in the plotter: “short” lags behind and stops in the wrong place.»
---
const byte BIT = 4;  // «2^4 = 16. En büyük değer 1023 × 16 = 16368: 16 bitlik int'e sığar.¦2^4 = 16. The largest value is 1023 × 16 = 16368, which fits into a 16-bit int.»

int «eksik¦tooShort» = 0;   // «Kesri atan süzgeç¦The filter that drops the fraction»
int «birikim¦stored» = 0;  // «Aynı değerin 16 katı¦16 times the value»

int «suz¦filter»(int x) {
  const int «YARIM¦HALF» = 1 << (BIT - 1);  // «Yuvarlamak için¦For rounding»
  «birikim¦stored» += x - ((«birikim¦stored» + «YARIM¦HALF») >> BIT);
  return («birikim¦stored» + «YARIM¦HALF») >> BIT;
}

void setup() {
  Serial.begin(115200);
  Serial.println("«adim  giris  eksik  tam¦step  input  short  exact»");  // «Giriş 0'dan 1000'e sıçrar.¦The input jumps from 0 to 1000.»
  for (int i = 1; i <= 160; i++) {
    «eksik¦tooShort» += (1000 - «eksik¦tooShort») / 16;
    int «tam¦exact» = «suz¦filter»(1000);
    if (i % 20) continue;
    char s[40];
    snprintf(s, sizeof(s), "%4d  %5d  %5d  %5d", i, 1000, «eksik¦tooShort», «tam¦exact»);
    Serial.println(s);
  }
  Serial.println();
}

void loop() {
  int x = analogRead(A0);
  «eksik¦tooShort» += (x - «eksik¦tooShort») / 16;
  Serial.print("«giris¦input»:");
  Serial.print(x);
  Serial.print(" «eksik¦short»:");
  Serial.print(«eksik¦tooShort»);
  Serial.print(" «tam¦exact»:");
  Serial.println(«suz¦filter»(x));
  delay(20);
}
