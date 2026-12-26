name: «Diziler¦Arrays»
title: «Diziler: en küçük, en büyük, sıralama¦Arrays: smallest, largest, sorting»
cat: basics
about: «Dizi, aynı türden değerleri tek ad altında tutar; ilk elemanın numarası 0'dır. Sıralama, eldeki oyun kâğıtlarını dizmek gibidir: sıradaki sayı sola doğru yerine taşınır.¦An array keeps values of one type under one name; the first has the number 0. Sorting works like cards in your hand: the next number moves left until it is in place.»
try: «Diziye yeni sayılar ekle, N kendiliğinden büyür. Sonra while satırındaki > işaretini < yap: sıra tersine döner.¦Add numbers to the array and N grows by itself. Then change > to < in the while line: the order turns around.»
---
int «olcum¦values»[] = {42, 17, 63, 8, 29, 55, 17};
const int N = sizeof(«olcum¦values») / sizeof(«olcum¦values»[0]);  // «Eleman sayısı: toplam bayt / bir elemanın baytı¦Number of elements: all bytes / bytes of one»

void «yaz¦show»() {
  for (int x : «olcum¦values») {  // «Bütün elemanları sırayla gezer.¦Visits all elements in turn.»
    Serial.print(x);
    Serial.print(' ');
  }
  Serial.println();
}

void setup() {
  Serial.begin(115200);
  «yaz¦show»();

  // «0 ile değil ilk elemanla başla; yoksa hepsi artıysa en küçük hep 0 çıkar.¦Start with the first element, not with 0; otherwise the smallest of positive numbers would always be 0.»
  int «enAz¦smallest» = «olcum¦values»[0], «enCok¦largest» = «olcum¦values»[0];
  long «toplam¦sum» = 0;
  for (int i = 0; i < N; i++) {
    if («olcum¦values»[i] < «enAz¦smallest») «enAz¦smallest» = «olcum¦values»[i];
    if («olcum¦values»[i] > «enCok¦largest») «enCok¦largest» = «olcum¦values»[i];
    «toplam¦sum» += «olcum¦values»[i];
  }
  Serial.print("«en kucuk¦smallest» ");
  Serial.print(«enAz¦smallest»);
  Serial.print(", «en buyuk¦largest» ");
  Serial.print(«enCok¦largest»);
  Serial.print(", «ortalama¦mean» ");
  Serial.println((float)«toplam¦sum» / N);

  for (int i = 1; i < N; i++) {  // «Soldaki i sayı her zaman sıralıdır.¦The i numbers on the left are always in order.»
    int x = «olcum¦values»[i], j = i;
    while (j > 0 && «olcum¦values»[j - 1] > x) {
      «olcum¦values»[j] = «olcum¦values»[j - 1];
      j--;
    }
    «olcum¦values»[j] = x;
    «yaz¦show»();
  }
  Serial.print("«ortanca¦median» ");
  Serial.println(«olcum¦values»[N / 2]);
}

void loop() {}
