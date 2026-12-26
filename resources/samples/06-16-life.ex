name: «Yasam_Oyunu¦Game_of_Life»
title: «Yaşam Oyunu (8×8 LED matris)¦Game of Life (8×8 LED matrix)»
cat: display
parts: «MAX7219'lu 8×8 LED matris modülü, düğme¦8×8 LED matrix module with MAX7219, button»
wiring: «VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13. Pin 2 → düğme → GND¦VCC → 5V, GND → GND, DIN → pin 11, CS → pin 10, CLK → pin 13. Pin 2 → button → GND»
about: «Her nokta bir hücredir. İki ya da üç komşusu olan yaşar, tam üç komşusu olan boş yerde yenisi doğar, diğerleri ölür. Kurallar bu kadar; hareket eden ve büyüyen şekiller kendiliğinden ortaya çıkar.¦Every dot is a cell. It lives on with two or three neighbours, a new one is born where an empty place has exactly three, all others die. Those are all the rules; shapes that move and grow appear by themselves.»
try: «Açılıştaki şekil köşegen boyunca yürür ve bir kenardan çıkıp öbüründen girer. Düğmeye bas: rastgele bir dünya kurulur. Kuralı değiştir (örneğin doğum için 3 yerine 2) ve ne olduğuna bak.¦The first shape walks along the diagonal, out on one side and in on the other. Press the button for a random world. Change the rule, such as 2 instead of 3 for a birth, and see what happens.»
---
const int DIN = 11, CS_PIN = 10, CLK = 13, «DUGME¦BUTTON» = 2;
const unsigned long «NESIL¦GENERATION» = 200;  // ms

// «Bir satır bir bayt, her bit bir hücre¦One row is a byte, every bit a cell»
byte «dunya¦world»[8] = {
  0b01000000,
  0b00100000,
  0b11100000,
};
unsigned int «nesil¦generation» = 0;

void «gonder¦send»(byte «yazmac¦register_», byte «deger¦value») {
  digitalWrite(CS_PIN, LOW);
  shiftOut(DIN, CLK, MSBFIRST, «yazmac¦register_»);
  shiftOut(DIN, CLK, MSBFIRST, «deger¦value»);
  digitalWrite(CS_PIN, HIGH);
}

int «komsu¦neighbours»(int r, int c) {
  int n = 0;
  for (int i = -1; i <= 1; i++)
    for (int j = -1; j <= 1; j++)
      if (i || j) n += bitRead(«dunya¦world»[(r + i) & 7], (c + j) & 7);  // «& 7: 8'den sonra 0, 0'dan önce 7¦& 7: after 7 comes 0, before 0 comes 7»
  return n;
}

// «Yeni nesil ayrı bir diziye yazılır: herkes aynı anın komşularını saymalı. Bir şey değiştiyse doğru döner.¦The next generation goes into its own array: everybody must count the neighbours of the same moment. Returns true if anything changed.»
bool «ilerle¦step»() {
  byte «yeni¦next»[8] = {0};
  for (int r = 0; r < 8; r++) {
    for (int c = 0; c < 8; c++) {
      int n = «komsu¦neighbours»(r, c);
      if (n == 3 || (n == 2 && bitRead(«dunya¦world»[r], c))) bitSet(«yeni¦next»[r], c);
    }
  }
  bool «degisti¦changed» = memcmp(«yeni¦next», «dunya¦world», 8) != 0;
  memcpy(«dunya¦world», «yeni¦next», 8);
  «nesil¦generation»++;
  return «degisti¦changed»;
}

void «rastgele¦randomWorld»() {
  Serial.print("«nesil¦generation» ");
  Serial.print(«nesil¦generation»);
  Serial.println("«: yeni dunya¦: a new world»");
  for (byte &«satir¦row» : «dunya¦world») «satir¦row» = random(256) & random(256);  // «İki sayının ortak bitleri: noktaların dörtte biri yanar.¦Bits that both numbers share: a quarter of the dots are lit.»
  «nesil¦generation» = 0;
}

void setup() {
  Serial.begin(115200);
  pinMode(DIN, OUTPUT);
  pinMode(CLK, OUTPUT);
  pinMode(CS_PIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  digitalWrite(CS_PIN, HIGH);
  // «Sınama kapalı, çözücü yok, 8 satır, düşük parlaklık, uyan¦Test off, no decoder, 8 rows, low brightness, wake up»
  const byte «AYAR¦SETTINGS»[][2] = {{0x0F, 0}, {0x09, 0}, {0x0B, 7}, {0x0A, 2}, {0x0C, 1}};
  for (const byte *a : «AYAR¦SETTINGS») «gonder¦send»(a[0], a[1]);
}

void loop() {
  static unsigned long «son¦last» = 0;
  static bool «basiliydi¦wasPressed» = false;
  if (millis() - «son¦last» < «NESIL¦GENERATION») return;
  «son¦last» = millis();

  for (int r = 0; r < 8; r++) «gonder¦send»(r + 1, «dunya¦world»[r]);

  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«basiliydi¦wasPressed») {
    randomSeed(micros());
    «rastgele¦randomWorld»();
  } else if (!«ilerle¦step»() || «nesil¦generation» > 300) {  // «Donup kaldı ya da hep aynı şekiller dönüyor¦Frozen, or the same shapes keep coming back»
    «rastgele¦randomWorld»();
  }
  «basiliydi¦wasPressed» = «basili¦pressed»;
}
