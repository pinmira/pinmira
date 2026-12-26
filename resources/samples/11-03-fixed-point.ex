name: «Sabit_Noktali_Hesap¦Fixed_Point»
title: «Ondalıklı hesabı hızlandır (sabit nokta)¦Faster decimals (fixed point)»
cat: math
about: «Uno'nun çipi ondalıklı sayı bilmez; her float işlemi uzun bir yazılımla yapılır. Çarpanı önceden 65536 ile büyütüp tam sayıyla çarpar, sonra sonucu 16 bit kaydırırsan neredeyse aynı değer çok daha çabuk çıkar.¦The chip of an Uno knows no decimals; every float operation is done by a long piece of software. Scale the factor by 65536 beforehand, multiply whole numbers and shift the result by 16 bits: almost the same value comes out much sooner.»
try: «BIT değerini 12 yap: hem yavaşlar hem hata büyür, çünkü 16 bit kaydırmak yalnızca iki baytı atlamaktır. Kendi çarpanında en büyük girişle çarpımın 2 milyarı aşmadığına bak.¦Set BITS to 12: it gets slower and less exact, because shifting by 16 bits only means skipping two bytes. With a factor of your own, check that the product with the largest input stays below 2 billion.»
---
const float «CARPAN¦FACTOR» = 0.37;
const int «BIT¦BITS» = 16;
const long «TAM_CARPAN¦FIXED_FACTOR» = «CARPAN¦FACTOR» * (1L << «BIT¦BITS») + 0.5;  // 0.37 * 65536 = 24248.32 → 24248

const int N = 1000;
volatile int «giris¦input»;  // «volatile: derleyici hesabı atlamasın ya da önceden yapmasın.¦volatile: keeps the compiler from skipping the work or doing it in advance.»
volatile int «cikis¦output»;

void «yaz¦show»(const char *«ad¦name», unsigned long us) {
  Serial.print(«ad¦name»);
  Serial.print((float)us / N, 2);  // «N turun toplamı µs, tek tur için N'e bölünür.¦The total is for N rounds, so divide by N.»
  Serial.println(" us");
}

void setup() {
  Serial.begin(115200);

  unsigned long t = micros();
  for (int i = 0; i < N; i++) {
    «giris¦input» = i;
    «cikis¦output» = «giris¦input» * «CARPAN¦FACTOR»;
  }
  «yaz¦show»("float:       ", micros() - t);

  t = micros();
  for (int i = 0; i < N; i++) {
    «giris¦input» = i;
    «cikis¦output» = («giris¦input» * «TAM_CARPAN¦FIXED_FACTOR») >> «BIT¦BITS»;
  }
  «yaz¦show»("«sabit nokta¦fixed point»: ", micros() - t);

  int «farkli¦different» = 0, «enBuyuk¦largest» = 0;
  for (int i = 0; i < 1024; i++) {
    int «fark¦error» = abs((int)(i * «CARPAN¦FACTOR») - (int)((i * «TAM_CARPAN¦FIXED_FACTOR») >> «BIT¦BITS»));
    if («fark¦error» > 0) «farkli¦different»++;
    «enBuyuk¦largest» = max(«enBuyuk¦largest», «fark¦error»);
  }
  Serial.print("«farkli sonuc¦different results»: ");
  Serial.print(«farkli¦different»);
  Serial.print(" / 1024, «en buyuk fark¦largest error»: ");
  Serial.println(«enBuyuk¦largest»);
}

void loop() {}
