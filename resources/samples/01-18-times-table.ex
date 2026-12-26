name: «Carpim_Tablosu¦Times_Table»
title: «Çarpım tablosu alıştırması¦Times table trainer»
cat: basics
about: «Çarpma soruları sorar ve cevabını denetler. Her sorunun bir ağırlığı vardır: yanlış yaptığın soru ağırlaşır ve daha sık gelir, doğru yaptıkça hafifler. Böylece zamanını bilmediklerine ayırırsın.¦Asks multiplications and checks your answer. Every question has a weight: one you got wrong becomes heavier and comes up more often, a right answer makes it lighter. So your time goes to the ones you do not know yet.»
try: «7 x 8'i birkaç kez bilerek yanlış cevapla ve ne kadar sık geldiğini gör.¦Answer 7 x 8 wrong a few times on purpose and see how often it comes back.»
---
const int «ILK¦FIRST» = 2, N = 8;  // «2'den 9'a kadar¦From 2 to 9»
byte «agirlik¦weight»[N][N];
int a, b, «dogru¦right» = 0, «toplam¦total» = 0;

// «Ağırlıklı seçim: bütün ağırlıkları bir çizgi üstünde yan yana diz, rastgele bir noktaya bas.¦Weighted choice: lay all weights side by side on a line and point at a random place.»
void «soruSec¦pickQuestion»() {
  int «uzunluk¦length» = 0;
  for (int i = 0; i < N; i++)
    for (int j = 0; j < N; j++) «uzunluk¦length» += «agirlik¦weight»[i][j];
  int «nokta¦point» = random(«uzunluk¦length»);
  for (a = 0; a < N; a++) {
    for (b = 0; b < N; b++) {
      «nokta¦point» -= «agirlik¦weight»[a][b];
      if («nokta¦point» < 0) return;
    }
  }
}

void «sor¦ask»() {
  «soruSec¦pickQuestion»();
  Serial.print(a + «ILK¦FIRST»);
  Serial.print(" x ");
  Serial.print(b + «ILK¦FIRST»);
  Serial.println(" = ?");
}

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(50);
  memset(«agirlik¦weight», 1, sizeof(«agirlik¦weight»));
  Serial.println("«Baslamak icin Enter'a bas¦Press Enter to start»");
  while (!Serial.available()) {}
  randomSeed(micros());  // «Bastığın an her seferinde başkadır.¦The moment you press is different every time.»
  while (Serial.available()) {
    Serial.read();
    delay(2);  // «Satırın geri kalanı da gelsin.¦Let the rest of the line arrive.»
  }
  «sor¦ask»();
}

void loop() {
  if (!Serial.available()) return;
  char «satir¦line»[8];
  «satir¦line»[Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1)] = 0;
  if (!isDigit(«satir¦line»[0])) return;

  int «cevap¦answer» = atoi(«satir¦line»), «sonuc¦result» = (a + «ILK¦FIRST») * (b + «ILK¦FIRST»);
  byte &w = «agirlik¦weight»[a][b];
  «toplam¦total»++;
  if («cevap¦answer» == «sonuc¦result») {
    «dogru¦right»++;
    if (w > 1) w /= 2;
    Serial.print("«dogru¦right»  ");
  } else {
    w = min(w * 2 + 4, 40);  // «Üst sınır olmasa tek bir soru hepsini bastırırdı.¦Without a limit, a single question would drown out all others.»
    Serial.print("«yanlis, dogrusu¦wrong, it is» ");
    Serial.print(«sonuc¦result»);
    Serial.print("  ");
  }
  Serial.print(«dogru¦right»);
  Serial.print('/');
  Serial.println(«toplam¦total»);
  «sor¦ask»();
}
