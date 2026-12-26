name: «Basili_Tut¦Hold_To_Repeat»
title: «Basılı tutunca hızlanan sayaç¦Counter that speeds up while held»
cat: digital
parts: «2 düğme¦2 push buttons»
wiring: «Pin 2 → artır düğmesi → GND. Pin 3 → azalt düğmesi → GND¦Pin 2 → up button → GND. Pin 3 → down button → GND»
about: «Kısa basış bir artırır; basılı tutunca saatlerdeki gibi kendiliğinden saymaya başlar ve iki saniye sonra onar onar gider. Her düğmenin durumu kendi yapısında durduğu için aynı fonksiyon ikisine de yeter.¦A short press adds one; holding it keeps counting like on a clock, and after two seconds in steps of ten. Each button keeps its own state in a struct, so one function serves both.»
try: «ILK_BEKLEME değerini 150 yap: tek basmak isterken iki sayı atlar. Bekleme bunun için vardır.¦Set FIRST_WAIT to 150: a single press often jumps by two. That is what the wait is for.»
---
const unsigned long «ILK_BEKLEME¦FIRST_WAIT» = 500, «TEKRAR¦REPEAT» = 100, «HIZLAN¦FASTER» = 2000;

struct «Dugme¦Button» {
  int pin;
  bool «basili¦held»;
  unsigned long «an¦since»;  // «Son değişme anı¦Moment of the last change»
  unsigned long «sonraki¦next»;  // «Basıştan kaç ms sonra yine sayılacak¦Counts again this many ms after the press»
};
«Dugme¦Button» «arti¦up» = {2, false, 0, 0}, «eksi¦down» = {3, false, 0, 0};

int «adim¦step»(«Dugme¦Button» &d) {
  bool «simdi¦now» = digitalRead(d.pin) == LOW;
  unsigned long «gecen¦passed» = millis() - d.«an¦since»;
  if («simdi¦now» != d.«basili¦held») {
    if («gecen¦passed» < 20) return 0;  // «Temas titremesi¦Contact bounce»
    d.«basili¦held» = «simdi¦now»;
    d.«an¦since» = millis();
    d.«sonraki¦next» = «ILK_BEKLEME¦FIRST_WAIT»;
    return «simdi¦now» ? 1 : 0;
  }
  if (!«simdi¦now» || «gecen¦passed» < d.«sonraki¦next») return 0;
  d.«sonraki¦next» += «TEKRAR¦REPEAT»;
  return «gecen¦passed» >= «HIZLAN¦FASTER» ? 10 : 1;
}

void setup() {
  Serial.begin(115200);
  pinMode(«arti¦up».pin, INPUT_PULLUP);
  pinMode(«eksi¦down».pin, INPUT_PULLUP);
}

void loop() {
  static int «deger¦value» = 0;
  // «Önce değişkene al: constrain bir makrodur, içindeki fonksiyonu iki kez çağırırdı.¦Into a variable first: constrain is a macro and would call the functions inside it twice.»
  int «yeni¦next» = «deger¦value» + «adim¦step»(«arti¦up») - «adim¦step»(«eksi¦down»);
  «yeni¦next» = constrain(«yeni¦next», 0, 999);
  if («yeni¦next» != «deger¦value») {
    «deger¦value» = «yeni¦next»;
    Serial.println(«deger¦value»);
  }
}
