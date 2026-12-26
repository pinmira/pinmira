name: «Sayi_Tahmini¦Number_Guess»
title: «Sayı tahmin oyunu¦Guess the number»
cat: games
about: «Kart 1 ile 100 arasında bir sayı tutar, sen monitörden tahmin edersin. Her cevap olasılıkların bir kısmını siler; hep kalanların ortasını seçersen en çok 7 tahminde bulursun, çünkü her tahmin kalanları yarıya indirir.¦The board thinks of a number from 1 to 100 and you guess it in the monitor. Every answer rules out some of the numbers; if you always pick the middle of the rest, you need 7 guesses at most, because every guess halves what is left.»
try: «Önce rastgele, sonra hep ortayı seçerek oyna ve tahmin sayılarını karşılaştır. 1000'e kadar oynasaydın kaç tahmin gerekirdi?¦Play at random first, then always pick the middle, and compare the number of guesses. How many would you need for 1 to 1000?»
---
const int «EN_COK¦HIGHEST» = 100;
int «gizli¦secret» = 0, «tahmin¦guesses» = 0;
int «alt¦low» = 1, «ust¦high» = «EN_COK¦HIGHEST»;

void «yeniOyun¦newGame»() {
  «gizli¦secret» = 0;  // «Sayı ilk tahminde seçilir; tahminin geldiği an onu rastgele yapar.¦The number is chosen at the first guess; its moment makes it random.»
  «tahmin¦guesses» = 0;
  «alt¦low» = 1;
  «ust¦high» = «EN_COK¦HIGHEST»;
  Serial.println("«1 ile 100 arasinda bir sayi tuttum. Tahminin?¦I am thinking of a number from 1 to 100. Your guess?»");
}

// «Satır tamamlanınca sayıyı, daha gelmediyse -1 verir.¦Returns the number once the line is complete, -1 before that.»
int «sayiOku¦readNumber»() {
  static char «satir¦line»[8];
  static byte n = 0;
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (n == 0) continue;
      «satir¦line»[n] = 0;
      n = 0;
      return atoi(«satir¦line»);  // «Sayı değilse 0¦0 when it is not a number»
    }
    if (n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
  }
  return -1;
}

void setup() {
  Serial.begin(115200);
  «yeniOyun¦newGame»();
}

void loop() {
  int x = «sayiOku¦readNumber»();
  if (x < 0) return;
  if (x < 1 || x > «EN_COK¦HIGHEST») {
    Serial.println("«1 ile 100 arasinda bir sayi yaz¦Write a number from 1 to 100»");
    return;
  }
  if («gizli¦secret» == 0) {
    randomSeed(micros());
    «gizli¦secret» = random(1, «EN_COK¦HIGHEST» + 1);
  }

  «tahmin¦guesses»++;
  if (x == «gizli¦secret») {
    Serial.print("«Bildin! Tahmin sayisi¦Correct! Guesses»: ");
    Serial.println(«tahmin¦guesses»);
    «yeniOyun¦newGame»();
    return;
  }
  if (x < «gizli¦secret») «alt¦low» = max(«alt¦low», x + 1);
  else «ust¦high» = min(«ust¦high», x - 1);
  Serial.print(x);
  Serial.print(x < «gizli¦secret» ? ": «daha buyuk¦higher»  (" : ": «daha kucuk¦lower»  (");
  Serial.print(«alt¦low»);
  Serial.print(" - ");
  Serial.print(«ust¦high»);
  Serial.println(")");
}
