name: «Pico2_Parola_Uretici¦Pico2_Password_Maker»
title: «Pico 2: Gerçek rastgele sayılardan parola üret¦Pico 2: Make passwords from true random numbers»
cat: families
boards: pico2
about: «random() her sayıyı bir öncekinden hesaplar: başlangıcı bilen, bütün parolaları bilir. RP2350'nin içinde gerçek bir rastgele sayı üreteci (TRNG) vardır; sayıları elektronik gürültüden gelir ve önceden bilinemez. Program ayrıca kalan alma hatasını önler: % ile bölmek ilk harfleri biraz kayırır.¦random() works out each number from the one before: who knows the start knows every password. The RP2350 has a true random number generator (TRNG) inside; its numbers come from electronic noise and cannot be predicted. The program also avoids the remainder mistake: dividing with % slightly favours the first letters.»
try: «Monitörden 8 ile 40 arasında bir uzunluk gönder. t gönderince 100.000 rakam çekilir ve hepsinin yaklaşık 10.000 kez geldiği görülür.¦Send a length between 8 and 40 from the monitor. With t it draws 100,000 digits and shows that each one comes about 10,000 times.»
---
// «Karışan harfler yok: 0-O, 1-l-I¦No letters that look alike: 0-O, 1-l-I»
const char «HARFLER¦LETTERS»[] = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789-_!?";
const uint32_t N = sizeof(«HARFLER¦LETTERS») - 1;

// «0 ile n-1 arası, hepsi tam eşit olasılıkla¦From 0 to n-1, all exactly equally likely»
uint32_t «cek¦draw»(uint32_t n) {
  // «2^32 sayı n'ye tam bölünmez; artan parça gelirse yeniden çek.¦2^32 numbers do not divide evenly by n; draw again when the odd piece comes up.»
  uint32_t «sinir¦limit» = 0xFFFFFFFF - (0xFFFFFFFF % n + 1) % n, x;
  do x = rp2040.hwrand32();
  while (x > «sinir¦limit»);
  return x % n;
}

void «parola¦password»(int «boy¦length») {
  for (int i = 0; i < «boy¦length»; i++) Serial.print(«HARFLER¦LETTERS»[«cek¦draw»(N)]);
  float bit = «boy¦length» * log2f(N);  // «Her harf log2(N) bit belirsizlik ekler.¦Each letter adds log2(N) bits of uncertainty.»
  Serial.printf("   %.0f bit: %s\n", bit, bit < 60 ? "«zayif¦weak»" : bit < 90 ? "«iyi¦good»" : "«cok guclu¦very strong»");
}

void «dene¦test»() {
  uint32_t «adet¦counts»[10] = {}, t = micros();
  for (int i = 0; i < 100000; i++) «adet¦counts»[«cek¦draw»(10)]++;
  t = micros() - t;
  for (int i = 0; i < 10; i++) Serial.printf("%d: %lu\n", i, (unsigned long)«adet¦counts»[i]);
  Serial.printf("«bir sayi¦one number» %.2f us\n", t / 100000.0);
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  static int «boy¦length» = 16;
  if (Serial.available()) {
    if (Serial.peek() == 't') {
      «dene¦test»();
    } else {
      int n = Serial.parseInt();
      if (n >= 8 && n <= 40) «boy¦length» = n;
    }
    while (Serial.available()) Serial.read();
  }
  «parola¦password»(«boy¦length»);
  delay(3000);
}
