name: «Degisken_Turleri¦Variable_Types»
title: «Değişken türleri ve taşma¦Variable types and overflow»
cat: basics
about: «Her türün tutabildiği en büyük sayı bellidir. Sınır aşılınca hata çıkmaz; işaretsiz sayılar sessizce sıfırdan başlar. Bu yüzden türü, beklediğin en büyük değere göre seç.¦Every type has a largest number it can hold. Going past it gives no error; unsigned numbers silently start again at zero. So choose the type by the largest value you expect.»
try: «1000UL yerine 1000U yaz: Uno'da ikinci sonuç da yanlış olur. UL, sayının unsigned long olduğunu söyler.¦Write 1000U instead of 1000UL: on an Uno the second result becomes wrong too. UL says that the number is an unsigned long.»
---
#include <limits.h>  // INT_MAX...

void «satir¦row»(const char *«tur¦type», int «bayt¦bytes», long «enAz¦lowest», unsigned long «enCok¦highest») {
  Serial.print(«tur¦type»);
  Serial.print(": ");
  Serial.print(«bayt¦bytes»);
  Serial.print(" «bayt¦bytes», ");
  Serial.print(«enAz¦lowest»);
  Serial.print(" ... ");
  Serial.println(«enCok¦highest»);
}

void setup() {
  Serial.begin(115200);
  «satir¦row»("byte", sizeof(byte), 0, 255);
  // «int karta göre değişir: Uno'da 2 bayt, ESP ve Pico'da 4 bayt.¦int depends on the board: 2 bytes on an Uno, 4 on an ESP or Pico.»
  «satir¦row»("int", sizeof(int), INT_MIN, INT_MAX);
  «satir¦row»("unsigned int", sizeof(unsigned int), 0, UINT_MAX);
  «satir¦row»("long", sizeof(long), LONG_MIN, LONG_MAX);
  «satir¦row»("unsigned long", sizeof(unsigned long), 0, ULONG_MAX);

  // «Hesap, sonucun değil çarpılanların türüyle yapılır. Uno'da 90000 - 65536 = 24464 kalır.¦The type of the factors counts, not that of the result. On an Uno 90000 - 65536 = 24464 is left.»
  unsigned int «saniye¦seconds» = 90;
  unsigned long «yanlis¦wrong» = «saniye¦seconds» * 1000U;
  unsigned long «dogru¦right» = «saniye¦seconds» * 1000UL;
  Serial.print("90 * 1000 = ");
  Serial.print(«yanlis¦wrong»);
  Serial.print(" / ");
  Serial.println(«dogru¦right»);

  // «float çok büyük olabilir ama yalnız ilk 7 basamağı doğrudur.¦A float can be huge, but only its first 7 digits are right.»
  float f = 16777216;
  Serial.print("float 16777216 + 1 = ");
  Serial.println(f + 1, 0);
}

void loop() {
  static byte «sayac¦counter» = 250;
  Serial.print("byte: ");
  Serial.println(«sayac¦counter»);
  «sayac¦counter»++;  // «255'ten sonra 0 gelir.¦After 255 comes 0.»
  delay(300);
}
