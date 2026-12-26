name: «Asal_Sayilar¦Prime_Numbers»
title: «Asal sayılar: iki yöntem, iki süre¦Prime numbers: two methods, two times»
cat: math
about: «Aynı soruya iki yol: her sayıyı bölenleriyle denemek ya da bir elekte asalların katlarını işaretlemek. Elek hiç bölme yapmadığı için çok daha hızlıdır, karşılığında RAM ister. Her sayıya bir bit yettiği için 4000 sayı 500 bayta sığar.¦Two ways to the same answer: trying the divisors of every number, or marking the multiples of primes in a sieve. The sieve does not divide at all, so it is much faster, but it needs RAM. One bit per number is enough: 4000 numbers fit into 500 bytes.»
try: «N'i 8000 yap: 1007 asal çıkmalı. Her 8000 sayı 1000 bayt RAM ister; Flash / RAM paneline bak.¦Set N to 8000: there should be 1007 primes. Every 8000 numbers take 1000 bytes of RAM; watch the Flash / RAM panel.»
---
const unsigned int N = 4000;
byte «elek¦sieve»[N / 8 + 1];  // «Her bit bir sayı: 1 ise asal değil.¦One bit per number: 1 means not a prime.»

bool «asalMi¦isPrime»(unsigned int x) {
  if (x % 2 == 0) return x == 2;
  for (unsigned int b = 3; (unsigned long)b * b <= x; b += 2) {  // «Kareköküne kadar denemek yeter.¦Trying up to the square root is enough.»
    if (x % b == 0) return false;
  }
  return x > 1;
}

unsigned int «denemeyle¦byDividing»() {
  unsigned int «sayi¦count» = 0;
  for (unsigned int x = 2; x < N; x++) «sayi¦count» += «asalMi¦isPrime»(x);
  return «sayi¦count»;
}

unsigned int «elekle¦bySieve»() {
  unsigned int «sayi¦count» = 0;
  for (unsigned int x = 2; x < N; x++) {
    if (bitRead(«elek¦sieve»[x / 8], x % 8)) continue;
    «sayi¦count»++;
    // «Daha küçük katlar önceki asallarla işaretlendi; x * x'ten başla.¦Smaller multiples were marked by earlier primes; start at x * x.»
    for (unsigned long k = (unsigned long)x * x; k < N; k += x) bitSet(«elek¦sieve»[k / 8], k % 8);
  }
  return «sayi¦count»;
}

void «olc¦measure»(const char *«ad¦name», unsigned int (*«yontem¦method»)()) {
  unsigned long t = micros();
  unsigned int «sayi¦count» = «yontem¦method»();
  t = micros() - t;
  Serial.print(«ad¦name»);
  Serial.print(": ");
  Serial.print(«sayi¦count»);
  Serial.print(" «asal¦primes», ");
  Serial.print(t / 1000.0, 1);
  Serial.println(" ms");
}

void setup() {
  Serial.begin(115200);
  «olc¦measure»("«bolerek¦dividing»", «denemeyle¦byDividing»);
  «olc¦measure»("«elekle¦sieve»", «elekle¦bySieve»);
  Serial.print("«en buyugu¦largest»: ");
  unsigned int x = N - 1;
  while (bitRead(«elek¦sieve»[x / 8], x % 8)) x--;
  Serial.println(x);
}

void loop() {}
