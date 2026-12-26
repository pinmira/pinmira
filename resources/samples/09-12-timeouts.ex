name: «Zaman_Asimi¦Timeouts»
title: «Her beklemenin bir sonu olsun¦Every wait needs an end»
cat: design
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Cevap vermeyen bir cihaz, sonu olmayan bir while döngüsünde bütün programı kilitler. Küçük bir sınıf her beklemeye süre verir ve program cevap gelmese de ne yapacağını bilir.¦A device that never answers locks up the whole program in an endless while loop. A small class gives every wait a limit, and the program knows what to do when no answer comes.»
try: «Hiçbir şey yazmadan ve düğmeye basmadan izle: program yine ilerler. Sonra bir ad yazıp düğmeye bas.¦Watch it without typing or pressing anything: the program still goes on. Then type a name and press the button.»
---
class «ZamanAsimi¦Timeout» {
 public:
  explicit «ZamanAsimi¦Timeout»(unsigned long ms) : _«bas¦start»(millis()), _«sure¦length»(ms) {}
  void «yenile¦restart»() { _«bas¦start» = millis(); }
  // «Çıkarma, millis() yaklaşık 50 günde bir sıfırlansa bile doğru sonuç verir. "millis() > bitis" vermez.¦The subtraction stays right even when millis() starts over after about 50 days. "millis() > end" does not.»
  bool «doldu¦expired»() const { return millis() - _«bas¦start» >= _«sure¦length»; }

 private:
  unsigned long _«bas¦start», _«sure¦length»;
};

const int «DUGME¦BUTTON» = 2;

// «Satır tamamlanırsa doğru, süre dolarsa yanlış döner. Süre, son gelen harften sonra yeniden başlar.¦True for a full line, false when time is up. The time starts again after every letter.»
bool «satirOku¦readLine»(char *«satir¦line», size_t «boy¦size», unsigned long ms) {
  «ZamanAsimi¦Timeout» «sessizlik¦silence»(ms);
  size_t n = 0;
  «satir¦line»[0] = 0;
  while (!«sessizlik¦silence».«doldu¦expired»()) {
    if (!Serial.available()) continue;
    char c = Serial.read();
    if (c == '\r') continue;
    if (c == '\n') return true;
    if (n < «boy¦size» - 1) {
      «satir¦line»[n++] = c;
      «satir¦line»[n] = 0;
    }
    «sessizlik¦silence».«yenile¦restart»();
  }
  return false;
}

bool «pinBekle¦waitForPin»(int pin, int «seviye¦level», unsigned long ms) {
  «ZamanAsimi¦Timeout» «sure¦limit»(ms);
  while (digitalRead(pin) != «seviye¦level»)
    if («sure¦limit».«doldu¦expired»()) return false;
  return true;
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
}

void loop() {
  char «ad¦name»[20];
  Serial.println("«Adin ne? (5 saniye)¦What is your name? (5 seconds)»");
  if (!«satirOku¦readLine»(«ad¦name», sizeof(«ad¦name»), 5000)) strcpy(«ad¦name», "«misafir¦guest»");  // «Cevap yoksa varsayılan¦No answer: use a default»
  Serial.print("«Merhaba¦Hello» ");
  Serial.println(«ad¦name»);

  Serial.println("«Dugmeye bas (3 saniye)¦Press the button (3 seconds)»");
  if («pinBekle¦waitForPin»(«DUGME¦BUTTON», LOW, 3000)) {
    Serial.println("«basildi¦pressed»");
    if (!«pinBekle¦waitForPin»(«DUGME¦BUTTON», HIGH, 2000)) Serial.println("«dugme takili kalmis olabilir¦the button may be stuck»");
  } else {
    Serial.println("«basilmadi, devam¦not pressed, going on»");
  }
  Serial.println();
}
