name: «Kelime_Oyunu¦Word_Game»
title: «Kelime bulma oyunu¦Guess the word»
cat: games
about: «Monitörden harf göndererek gizli kelimeyi bul; altı yanlış hakkın var. Denediğin harflerin hepsi tek bir sayıda durur: a için 0. bit, b için 1. bit. Kelimenin açık harfleri de bu sayıdan çıkar, ayrıca tutulmaz.¦Find the hidden word by sending letters from the monitor; you have six wrong guesses. All letters you tried live in one single number: bit 0 for a, bit 1 for b. The letters shown in the word come from this number, too; nothing else is stored.»
try: «Listeye kendi kelimelerini ekle; küçük harf kullan, Türkçe harf kullanma. Sonra her kelime için bir ipucu yazdır.¦Add words of your own to the list, in small letters. Then print a hint for each word.»
---
const char *const «KELIME¦WORDS»[] = {
  "«kelebek¦butterfly»", "«portakal¦orange»", "«merdiven¦ladder»", "«telefon¦telephone»", "«bilgisayar¦computer»", "«tornavida¦screwdriver»",
  "«kaplumbaga¦turtle»", "«astronot¦astronaut»", "«patates¦potato»", "«robot¦robot»", "«pencere¦window»", "«sandalye¦chair»",
};
const int N = sizeof(«KELIME¦WORDS») / sizeof(«KELIME¦WORDS»[0]), «HAK¦LIVES» = 6;

const char *«kelime¦secret»;
uint32_t «denenen¦tried»;  // «26 harfe 26 bit yeter; dizi kullanmak 26 bayt isterdi.¦26 letters fit into 26 bits; an array would take 26 bytes.»
int «kalan¦left»;

bool «denendi¦isTried»(char «harf¦letter») {
  return «denenen¦tried» >> («harf¦letter» - 'a') & 1;
}

// «Kelimeyi yazar; gizli harf kalmadıysa doğru döner.¦Prints the word; returns true when no letter is hidden.»
bool «goster¦show»() {
  bool «tamam¦complete» = true;
  for (const char *p = «kelime¦secret»; *p; p++) {
    Serial.print(«denendi¦isTried»(*p) ? *p : '_');
    Serial.print(' ');
    if (!«denendi¦isTried»(*p)) «tamam¦complete» = false;
  }
  Serial.print("   «hak¦lives»: ");
  Serial.println(«kalan¦left»);
  return «tamam¦complete»;
}

void «yeniOyun¦newGame»() {
  randomSeed(micros());  // «Bir önceki oyunun bittiği an, sıradaki kelimeyi seçer.¦The moment the last game ended picks the next word.»
  «kelime¦secret» = «KELIME¦WORDS»[random(N)];
  «denenen¦tried» = 0;
  «kalan¦left» = «HAK¦LIVES»;
  Serial.println("«Yeni kelime. Harf gonder.¦A new word. Send a letter.»");
  «goster¦show»();
}

void setup() {
  Serial.begin(115200);
  Serial.println("«Baslamak icin bir harf gonder¦Send any letter to start»");
  while (!Serial.available()) {}
  Serial.read();
  «yeniOyun¦newGame»();
}

void loop() {
  if (!Serial.available()) return;
  char c = tolower(Serial.read());
  if (c < 'a' || c > 'z') return;
  if («denendi¦isTried»(c)) {
    Serial.print(c);
    Serial.println("«: bunu denemistin¦: you have tried that»");
    return;
  }

  «denenen¦tried» |= 1UL << (c - 'a');
  if (!strchr(«kelime¦secret», c)) «kalan¦left»--;
  bool «tamam¦complete» = «goster¦show»();
  if (!«tamam¦complete» && «kalan¦left» > 0) return;

  Serial.print(«tamam¦complete» ? "«Bildin¦You got it»: " : "«Olmadi, kelime suydu¦Out of lives, the word was»: ");
  Serial.println(«kelime¦secret»);
  «yeniOyun¦newGame»();
}
