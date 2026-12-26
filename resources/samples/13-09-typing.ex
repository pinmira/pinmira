name: «Yazma_Hizi¦Typing_Speed»
title: «Yazma hızı ve yanlış sayısı¦Typing speed and mistakes»
cat: games
about: «Gösterilen cümleyi yazıp Enter'a bas; hızını ve yanlışlarını görürsün. Harfleri sırayla karşılaştırmak haksız olurdu: tek bir harf atlayınca gerisi hep yanlış çıkardı. Bunun yerine, yazdığını doğruya çevirmek için en az kaç düzeltme gerektiği sayılır.¦Type the sentence and press Enter to see your speed and your mistakes. Comparing letter by letter would be unfair: after one missing letter, all the rest would count as wrong. Instead the program counts the smallest number of corrections that turn your text into the right one.»
try: «Bir harfi atla, iki harfin yerini değiştir ve bir harf fazla yaz: 1, 2 ve 1 yanlış sayılır.¦Leave out a letter, swap two letters, type one letter too many: that counts as 1, 2 and 1 mistakes.»
---
const byte «EN_UZUN¦LONGEST» = 60;
const char *const «CUMLE¦SENTENCES»[] = {
  "«kucuk bir isik karanlik odayi aydinlatir¦a small light can fill a dark room»",
  "«her uzun yol tek bir adimla baslar¦every long way begins with one step»",
  "«usta isini aletinden once ellerinden bilir¦good tools do not make a good worker»",
  "«yavas yazan az yanlis yapar, sonra hizlanir¦type slowly first and the speed will come»",
};
const int N = sizeof(«CUMLE¦SENTENCES») / sizeof(«CUMLE¦SENTENCES»[0]);
int «sira¦current» = 0;
unsigned long «baslangic¦started»;

// «Düzeltme uzaklığı: harf ekleme, silme ve değiştirmenin en az sayısı. Tablonun yalnız bir satırı saklanır.¦Edit distance: the smallest number of letters to insert, delete or replace. Only one row of the table is kept.»
int «yanlisSay¦mistakes»(const char *a, const char *b) {
  byte «satir¦row»[«EN_UZUN¦LONGEST» + 1];
  int n = strlen(b);
  for (int j = 0; j <= n; j++) «satir¦row»[j] = j;
  for (int i = 1; a[i - 1]; i++) {
    byte «capraz¦diagonal» = «satir¦row»[0];
    «satir¦row»[0] = i;
    for (int j = 1; j <= n; j++) {
      byte «ust¦above» = «satir¦row»[j];
      byte «en¦best» = «capraz¦diagonal» + (a[i - 1] != b[j - 1]);           // «Aynı ya da değiştir¦Same or replace»
      «en¦best» = min(«en¦best», (byte)(min(«ust¦above», «satir¦row»[j - 1]) + 1));  // «Sil ya da ekle¦Delete or insert»
      «satir¦row»[j] = «en¦best»;
      «capraz¦diagonal» = «ust¦above»;
    }
  }
  return «satir¦row»[n];
}

void «sor¦ask»() {
  Serial.println();
  Serial.println(«CUMLE¦SENTENCES»[«sira¦current»]);
  «baslangic¦started» = millis();
}

void setup() {
  Serial.begin(115200);
  Serial.println("«Hazirsan Enter'a bas, cumle gelince yaz¦Press Enter when ready, then type the sentence»");
}

void loop() {
  static char «yazi¦text»[«EN_UZUN¦LONGEST» + 1];
  static byte n = 0;
  static bool «basladi¦running» = false;
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c == '\r') return;
  if (c != '\n') {
    if (n < «EN_UZUN¦LONGEST») «yazi¦text»[n++] = c;
    return;
  }
  «yazi¦text»[n] = 0;
  n = 0;
  if («basladi¦running») {
    float «dakika¦minutes» = (millis() - «baslangic¦started») / 60000.0;
    const char *«dogru¦right» = «CUMLE¦SENTENCES»[«sira¦current»];
    Serial.print(strlen(«yazi¦text») / 5.0 / «dakika¦minutes», 0);  // «Ölçü olarak bir kelime 5 harf sayılır.¦As a measure, a word counts as 5 letters.»
    Serial.print(" «kelime/dakika, yanlis¦words per minute, mistakes»: ");
    Serial.println(«yanlisSay¦mistakes»(«yazi¦text», «dogru¦right»));
    «sira¦current» = («sira¦current» + 1) % N;
  }
  «basladi¦running» = true;
  «sor¦ask»();  // «Süre cümle görünür görünmez başlar.¦The time starts as soon as the sentence shows.»
}
