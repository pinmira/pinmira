name: «Engelden_Kacan_Robot¦Obstacle_Robot»
title: «Engelden kaçan robot¦Robot that avoids obstacles»
cat: motors
boards: uno, leonardo, megaavr, renesas_uno
parts: «İki motorlu araba gövdesi, L298N sürücü, HC-SR04, düğme, motorlar için ayrı pil (4-6 kalem pil, 6-9 V; küçük 9 V blok pil yetmez), kart için USB'li taşınabilir şarj aleti (powerbank)¦Car chassis with two motors, L298N driver, HC-SR04, push button, separate battery for the motors (4 to 6 AA cells, 6-9 V; a small 9 V block is too weak), a USB power bank for the board»
wiring: «L298N: ENA → 5, IN1 → 7, IN2 → 8 (sol motor); ENB → 6, IN3 → 9, IN4 → 10 (sağ motor); ENA ve ENB köprülerini çıkar. Pil + → 12V ucu, pil - ile kartın GND'si birleşik; 12V ucunun yanındaki köprü yerinde kalır. Kart USB'den powerbank ile beslenir. HC-SR04: TRIG → 4, ECHO → 3, VCC → 5V, GND → GND. Pin 2 → düğme → GND¦L298N: ENA → 5, IN1 → 7, IN2 → 8 (left motor); ENB → 6, IN3 → 9, IN4 → 10 (right motor); take off the jumpers of ENA and ENB. Battery + → the 12V terminal, battery - joined with GND of the board; the jumper next to the 12V terminal stays on. The board itself runs from the power bank on USB. HC-SR04: TRIG → 4, ECHO → 3, VCC → 5V, GND → GND. Pin 2 → button → GND»
about: «Robot her an dört işten birindedir: bekler, ilerler, geri çekilir ya da döner. Hiçbir yerde delay() ile beklemez, bu yüzden düğme her zaman durdurur. Ses yumuşak ya da eğik bir yüzeyden geri dönmeyebilir. Bu yüzden uzaklık üç saniye hiç değişmezse ya da 15 saniye hiç yankı gelmezse robot takıldığını varsayar ve yine geri çekilir.¦At any moment the robot is doing one of four things: waiting, driving, backing off or turning. It never waits in a delay(), so the button always stops it. Sound may not come back from a soft or slanted surface. So if the distance does not change for three seconds, or if there is no echo for 15 seconds, the robot assumes that it is stuck and backs off as well.»
try: «Robot düz gitmiyorsa hızlı motorun DUZELT değerini 90'a indir. Önce tekerlekler havadayken dene. Dönüşü hep sağa yap ve bir köşede ne olduğunu gör.¦If the robot does not drive straight, lower TRIM of the faster motor to 90. Test it with the wheels off the ground first. Make it always turn right and see what happens in a corner.»
---
const int «SOL¦LEFT»[] = {5, 7, 8}, «SAG¦RIGHT»[] = {6, 9, 10};  // «hız, ileri, geri¦speed, forwards, backwards»
const int «DUZELT_SOL¦TRIM_LEFT» = 100, «DUZELT_SAG¦TRIM_RIGHT» = 100;  // %
const int TRIG = 4, ECHO = 3, «DUGME¦BUTTON» = 2;
const int «YAKIN¦NEAR» = 25;  // cm

enum «Is¦Job» { «BEKLE¦WAIT», «ILERLE¦DRIVE», «GERI¦BACK», «DON¦TURN» };
const char *const «AD¦NAME»[] = {"«bekliyor¦waiting»", "«ilerliyor¦driving»", "«geri cekiliyor¦backing off»", "«donuyor¦turning»"};
«Is¦Job» «durum¦state» = «BEKLE¦WAIT»;
unsigned long «basladi¦since» = 0;

void motor(const int *m, int «guc¦power», int «duzelt¦trim») {  // «-255 ... 255; eksi geri¦-255 ... 255; negative is backwards»
  digitalWrite(m[1], «guc¦power» > 0 ? HIGH : LOW);
  digitalWrite(m[2], «guc¦power» < 0 ? HIGH : LOW);
  analogWrite(m[0], (long)abs(«guc¦power») * «duzelt¦trim» / 100);
}

void «sur¦drive»(int «sol¦left», int «sag¦right») {
  motor(«SOL¦LEFT», «sol¦left», «DUZELT_SOL¦TRIM_LEFT»);
  motor(«SAG¦RIGHT», «sag¦right», «DUZELT_SAG¦TRIM_RIGHT»);
}

void «gec¦change»(«Is¦Job» «yeni¦next») {
  static bool «sagaDon¦turnRight» = false;
  «durum¦state» = «yeni¦next»;
  «basladi¦since» = millis();
  Serial.println(«AD¦NAME»[«yeni¦next»]);
  switch («yeni¦next») {
    case «BEKLE¦WAIT»: «sur¦drive»(0, 0); break;
    case «ILERLE¦DRIVE»: «sur¦drive»(180, 180); break;
    case «GERI¦BACK»: «sur¦drive»(-150, -150); break;
    case «DON¦TURN»:
      «sagaDon¦turnRight» = random(4) ? «sagaDon¦turnRight» : !«sagaDon¦turnRight»;  // «Çoğu zaman aynı yön: köşede sağ-sol diye takılıp kalmaz.¦Mostly the same direction, so it does not get caught between left and right in a corner.»
      if («sagaDon¦turnRight») «sur¦drive»(170, -170);
      else «sur¦drive»(-170, 170);
  }
}

int «uzaklik¦distance»() {  // «cm; yankı yoksa 200¦cm; 200 if there is no echo»
  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);
  unsigned long us = pulseIn(ECHO, HIGH, 12000);  // «En çok 2 m bekle: 12 ms.¦Wait for 2 m at most: 12 ms.»
  return us ? us / 58 : 200;
}

bool «takildi¦stuck»(int cm) {
  static int «referans¦reference» = 0;
  static unsigned long «an¦since» = 0;
  if («durum¦state» != «ILERLE¦DRIVE» || abs(cm - «referans¦reference») > 2) {
    «referans¦reference» = cm;
    «an¦since» = millis();
    return false;
  }
  return millis() - «an¦since» > (cm < 200 ? 3000UL : 15000UL);  // «Yankı yoksa önünde boş bir oda da olabilir, yumuşak bir koltuk da.¦Without an echo there may be an empty room ahead or a soft sofa.»
}

bool «basildi¦pressed»() {
  static bool «onceki¦last» = false;
  static unsigned long «an¦since» = 0;
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («simdi¦now» == «onceki¦last» || millis() - «an¦since» < 30) return false;
  «onceki¦last» = «simdi¦now»;
  «an¦since» = millis();
  return «simdi¦now»;
}

void setup() {
  Serial.begin(115200);
  for (int p : «SOL¦LEFT») pinMode(p, OUTPUT);
  for (int p : «SAG¦RIGHT») pinMode(p, OUTPUT);
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  randomSeed(analogRead(A0));
  «gec¦change»(«BEKLE¦WAIT»);  // «Pil takılınca kendiliğinden yürümez; düğmeyi bekler.¦It does not drive off when the battery goes in; it waits for the button.»
}

void loop() {
  static unsigned long «sonOlcum¦lastLook» = 0;
  static int cm = 200;
  if («basildi¦pressed»()) «gec¦change»(«durum¦state» == «BEKLE¦WAIT» ? «ILERLE¦DRIVE» : «BEKLE¦WAIT»);
  if (millis() - «sonOlcum¦lastLook» >= 60) {  // «Eski yankılar sönsün.¦Let old echoes fade away.»
    «sonOlcum¦lastLook» = millis();
    cm = «uzaklik¦distance»();
  }

  unsigned long «sure¦elapsed» = millis() - «basladi¦since»;
  bool «sikisti¦trapped» = «takildi¦stuck»(cm);  // «Her turda sorulur: ilerlemiyorken süre baştan başlar.¦Asked in every round: while it is not driving, the time starts over.»
  switch («durum¦state») {
    case «BEKLE¦WAIT»: break;
    case «ILERLE¦DRIVE»:
      if (cm < «YAKIN¦NEAR» || «sikisti¦trapped») «gec¦change»(«GERI¦BACK»);
      break;
    case «GERI¦BACK»:
      if («sure¦elapsed» > 400) «gec¦change»(«DON¦TURN»);
      break;
    case «DON¦TURN»:  // «En az 300 ms dön, sonra yol açılana kadar sürdür.¦Turn for at least 300 ms, then go on until the way is clear.»
      if («sure¦elapsed» > 300 && cm > «YAKIN¦NEAR» * 2) «gec¦change»(«ILERLE¦DRIVE»);
      break;
  }
}
