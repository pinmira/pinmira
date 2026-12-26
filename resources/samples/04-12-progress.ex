name: «Ilerleme_Cubugu¦Progress_Bar»
title: «Uzun işler için ilerleme çubuğu¦Progress bar for long jobs»
cat: serial
about: «Uzun bir hesap sırasında kart donmuş gibi görünür. Bu çubuk yalnız uzar: her seferinde sadece yeni kareler yazılır, satır silinip baştan çizilmez. Bu yüzden her monitörde ve kaydedilen dosyada düzgün görünür.¦During a long calculation the board seems to be dead. This bar only grows: each time just the new marks are printed, and the line is never erased and drawn again. So it looks right in every monitor and in a saved file.»
try: «GENISLIK değerini 20 yap. Sonra ilerle() satırını sil ve hesabın ne kadar hızlandığına bak: çubuk neredeyse hiç zaman almaz.¦Set WIDTH to 20. Then remove the line with progress() and see how much faster it gets: the bar takes hardly any time.»
---
const byte «GENISLIK¦WIDTH» = 50;

// «Kaç karenin çizilmiş olması gerektiğini bulur ve yalnız eksik olanları yazar.¦Works out how many marks there should be and prints only the missing ones.»
void «ilerle¦progress»(unsigned long «biten¦done», unsigned long «toplam¦total») {
  static byte «cizilen¦drawn» = 0;
  byte «hedef¦target» = «biten¦done» * «GENISLIK¦WIDTH» / «toplam¦total»;
  while («cizilen¦drawn» < «hedef¦target») {
    Serial.print('#');
    «cizilen¦drawn»++;
  }
  if («biten¦done» == «toplam¦total») {
    Serial.println();
    «cizilen¦drawn» = 0;  // «Bir sonraki iş için¦For the next job»
  }
}

// «Çubuğun ucu nereye gelecek, baştan görünsün.¦Shows from the start where the bar will end.»
void «cetvel¦ruler»() {
  for (byte i = 0; i < «GENISLIK¦WIDTH»; i++) Serial.print(i == 0 || i == «GENISLIK¦WIDTH» - 1 ? '|' : i == «GENISLIK¦WIDTH» / 2 ? '+' : '-');
  Serial.println();
}

// «Örnek iş: n'e kadar olan sayılardan kaçının karesi 7'ye bölününce 1 kalır?¦A sample job: how often does the square of a number up to n leave a remainder of 1 when divided by 7?»
unsigned int «uzunIs¦longJob»(unsigned long n) {
  unsigned int «sayi¦count» = 0;
  for (unsigned long i = 1; i <= n; i++) {
    if (i * i % 7 == 1) «sayi¦count»++;
    if (i % 200 == 0) «ilerle¦progress»(i, n);
  }
  return «sayi¦count»;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  «cetvel¦ruler»();
  unsigned long «bas¦start» = millis();
  unsigned int «sonuc¦result» = «uzunIs¦longJob»(40000);
  Serial.print("«sonuc¦result»: ");
  Serial.print(«sonuc¦result»);
  Serial.print(", ");
  Serial.print(millis() - «bas¦start»);
  Serial.println(" ms");
  delay(3000);
}
