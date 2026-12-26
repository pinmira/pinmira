name: «Yilan_Oyunu¦Snake»
title: «8×8 matriste yılan¦Snake on an 8×8 matrix»
cat: games
parts: «MAX7219'lu 8×8 LED matris modülü, 2 düğme¦8×8 LED matrix module with MAX7219, 2 buttons»
wiring: «VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13. Pin 2 → sola dön düğmesi → GND, pin 3 → sağa dön düğmesi → GND¦VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13. Pin 2 → turn-left button → GND, pin 3 → turn-right button → GND»
about: «Yılan ilerlerken gövdesi hiç taşınmaz: başa yeni bir nokta eklenir, kuyruktan biri bırakılır. Bunun için halka biçiminde bir dizi yeter ve 60 noktalık yılan da 3 noktalık kadar hızlı ilerler. Kenardan çıkan öbür taraftan girer.¦When the snake moves, its body is never shifted: a new dot is added at the head and one is let go at the tail. A ring-shaped array is enough for that, and a snake of 60 dots moves as fast as one of 3. Leaving on one side, it comes in on the other.»
try: «Kenarları duvar yap: & 7 yerine sınırı denetle ve çarpınca oyunu bitir.¦Turn the edges into walls: check the border instead of using & 7, and end the game when the snake hits it.»
---
const int DIN = 11, CS_PIN = 10, CLK = 13, «SOL¦LEFT» = 2, «SAG¦RIGHT» = 3;
const int8_t DX[] = {0, 1, 0, -1}, DY[] = {-1, 0, 1, 0};  // «Yukarı, sağa, aşağı, sola¦Up, right, down, left»

byte «govde¦body»[64];  // «Her nokta tek bayt: satır * 8 + sütun¦Each dot is one byte: row * 8 + column»
byte «bas¦head», «boy¦length», «yem¦food»;
int «yon¦direction», «donus¦turn»;

void «gonder¦send»(byte «yazmac¦register_», byte «deger¦value») {
  digitalWrite(CS_PIN, LOW);
  shiftOut(DIN, CLK, MSBFIRST, «yazmac¦register_»);
  shiftOut(DIN, CLK, MSBFIRST, «deger¦value»);
  digitalWrite(CS_PIN, HIGH);
}

byte «parca¦part»(byte i) {  // «0: baş, 1: ondan sonraki...¦0: the head, 1: the next one...»
  return «govde¦body»[(«bas¦head» + 64 - i) % 64];
}

bool «dolu¦isBody»(byte «nokta¦dot», byte «sayi¦count») {
  for (byte i = 0; i < «sayi¦count»; i++)
    if («parca¦part»(i) == «nokta¦dot») return true;
  return false;
}

void «yemKoy¦placeFood»() {  // «Boş noktalardan rastgele biri¦One of the empty dots, by chance»
  byte k = random(64 - «boy¦length»);
  for («yem¦food» = 0; «dolu¦isBody»(«yem¦food», «boy¦length») || k--; «yem¦food»++) {}
}

void «yeniOyun¦newGame»() {
  «boy¦length» = 3;
  «bas¦head» = 2;
  for (byte i = 0; i < 3; i++) «govde¦body»[i] = 4 * 8 + 1 + i;
  «yon¦direction» = 1;
  «donus¦turn» = 0;
  «yemKoy¦placeFood»();
  Serial.println("«Yeni oyun¦New game»");
}

void «ciz¦draw»(bool «yemGoster¦showFood») {
  byte «satir¦rows»[8] = {0};
  for (byte i = 0; i < «boy¦length»; i++) bitSet(«satir¦rows»[«parca¦part»(i) / 8], 7 - «parca¦part»(i) % 8);
  if («yemGoster¦showFood») bitSet(«satir¦rows»[«yem¦food» / 8], 7 - «yem¦food» % 8);
  for (byte r = 0; r < 8; r++) «gonder¦send»(r + 1, «satir¦rows»[r]);
}

bool «ilerle¦step»() {  // «Kendine çarptıysa yanlış döner.¦Returns false if the snake ran into itself.»
  «yon¦direction» = («yon¦direction» + «donus¦turn» + 4) % 4;
  «donus¦turn» = 0;
  byte n = «parca¦part»(0), y = (n / 8 + DY[«yon¦direction»]) & 7, x = (n % 8 + DX[«yon¦direction»]) & 7, «yeni¦next» = y * 8 + x;
  bool «yedi¦eats» = «yeni¦next» == «yem¦food»;
  if («dolu¦isBody»(«yeni¦next», «yedi¦eats» ? «boy¦length» : «boy¦length» - 1)) return false;  // «Kuyruk aynı anda çekilir; oraya girilebilir.¦The tail moves away at the same moment, so its place is free.»
  «bas¦head» = («bas¦head» + 1) % 64;
  «govde¦body»[«bas¦head»] = «yeni¦next»;
  if (!«yedi¦eats») return true;
  «boy¦length»++;
  Serial.println(«boy¦length» - 3);
  if («boy¦length» == 64) return false;  // «Bütün ekran yılan: kazandın.¦The whole screen is snake: you have won.»
  «yemKoy¦placeFood»();
  return true;
}

void setup() {
  Serial.begin(115200);
  pinMode(DIN, OUTPUT);
  pinMode(CLK, OUTPUT);
  pinMode(CS_PIN, OUTPUT);
  digitalWrite(CS_PIN, HIGH);
  pinMode(«SOL¦LEFT», INPUT_PULLUP);
  pinMode(«SAG¦RIGHT», INPUT_PULLUP);
  // «Sınama kapalı, çözücü yok, 8 satır, düşük parlaklık, uyan¦Test off, no decoder, 8 rows, low brightness, wake up»
  const byte «AYAR¦SETTINGS»[][2] = {{0x0F, 0}, {0x09, 0}, {0x0B, 7}, {0x0A, 2}, {0x0C, 1}};
  for (const byte *a : «AYAR¦SETTINGS») «gonder¦send»(a[0], a[1]);
  «yeniOyun¦newGame»();
}

void loop() {
  static unsigned long «son¦last» = 0;
  static bool «solOnce¦leftBefore» = false, «sagOnce¦rightBefore» = false;
  bool «sol¦left» = digitalRead(«SOL¦LEFT») == LOW, «sag¦right» = digitalRead(«SAG¦RIGHT») == LOW;
  if («sol¦left» && !«solOnce¦leftBefore») «donus¦turn» = -1;  // «Bir adımda en çok bir dönüş; geri dönüp kendine çarpamaz.¦One turn per step at most, so it cannot reverse into itself.»
  if («sag¦right» && !«sagOnce¦rightBefore») «donus¦turn» = 1;
  «solOnce¦leftBefore» = «sol¦left»;
  «sagOnce¦rightBefore» = «sag¦right»;
  «ciz¦draw»(millis() % 250 < 170);  // «Yem yanıp söner.¦The food blinks.»
  delay(10);

  unsigned long «bekle¦wait» = max(120, 420 - 12 * «boy¦length»);  // «Uzadıkça hızlanır.¦The longer, the faster.»
  if (millis() - «son¦last» < «bekle¦wait») return;
  «son¦last» = millis();
  if («ilerle¦step»()) return;

  Serial.print("«Bitti. Puan¦Game over. Score»: ");
  Serial.println(«boy¦length» - 3);
  randomSeed(micros());
  delay(1500);
  «yeniOyun¦newGame»();
}
