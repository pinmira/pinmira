name: «Joystickle_Iki_Servo¦Pan_and_Tilt»
title: «Joystickle iki servo (sağa-sola, yukarı-aşağı)¦Two servos with a joystick (pan and tilt)»
cat: motors
boards: avr
lib: Servo
parts: «2 adet SG90 servo, joystick modülü, servolar için ayrı 5 V besleme¦2 SG90 servos, joystick module, separate 5 V supply for the servos»
wiring: «Turuncu kablolar → pin 9 (sağa-sola) ve pin 10 (yukarı-aşağı). Kırmızılar → ayrı 5 V besleme, kahverengiler → GND; kartın GND'si de beslemeninkine bağlı. Joystick: VRx → A0, VRy → A1, +5V → 5V, GND → GND¦Orange wires → pin 9 (pan) and pin 10 (tilt). Red wires → separate 5 V supply, brown wires → GND; connect the GND of the board to that of the supply. Joystick: VRx → A0, VRy → A1, +5V → 5V, GND → GND»
about: «Joystickin eğimi açıyı değil dönüş hızını belirler. Bu yüzden kolu bırakınca servolar ortaya dönmez, oldukları yerde kalır; kamera ayakları böyle çalışır.¦The joystick does not set the angle but the speed of turning. When you let go, the servos stay where they are instead of returning to the middle; camera mounts work this way.»
try: «HIZ değerini 30 yap: ince ayar kolaylaşır. ORTA_BOSLUK değerini 0 yap: kol ortadayken bile servo yavaşça kayar.¦Set SPEED to 30 for finer control. Set DEAD_ZONE to 0 and a servo creeps even with the stick in the middle.»
---
#include <Servo.h>

const int «KOL¦STICK»[2] = {A0, A1}, «SERVO_PINI¦SERVO_PIN»[2] = {9, 10};
const int «EN_AZ¦LOWEST»[2] = {0, 30}, «EN_COK¦HIGHEST»[2] = {180, 120};  // «İkinci servo gövdeye çarpmasın.¦Keeps the second servo from hitting the frame.»
const int «HIZ¦SPEED» = 90;            // «Kol sonuna kadar itilince saniyede derece¦Degrees per second with the stick pushed all the way»
const int «ORTA_BOSLUK¦DEAD_ZONE» = 60;  // «Bırakılan kol tam 512'de durmaz.¦A released stick does not rest at exactly 512.»
const unsigned long «ADIM¦STEP» = 20;    // «Servo da saniyede 50 komut alır.¦A servo takes 50 commands a second, too.»

Servo servo[2];
float «aci¦angle»[2] = {90, 75};

void setup() {
  Serial.begin(115200);
  for (int i = 0; i < 2; i++) {
    servo[i].write(«aci¦angle»[i]);  // «Bağlamadan önce yaz ki ilk hareketi buraya olsun.¦Write before attaching, so it goes straight to this angle.»
    servo[i].attach(«SERVO_PINI¦SERVO_PIN»[i]);
  }
}

void loop() {
  static unsigned long «son¦last» = 0;
  if (millis() - «son¦last» < «ADIM¦STEP») return;
  «son¦last» += «ADIM¦STEP»;

  bool «oynadi¦moved» = false;
  for (int i = 0; i < 2; i++) {
    int x = analogRead(«KOL¦STICK»[i]) - 512;
    if (abs(x) < «ORTA_BOSLUK¦DEAD_ZONE») continue;
    float «yeni¦next» = «aci¦angle»[i] + x / 512.0 * «HIZ¦SPEED» * «ADIM¦STEP» / 1000;
    «yeni¦next» = constrain(«yeni¦next», «EN_AZ¦LOWEST»[i], «EN_COK¦HIGHEST»[i]);
    if (round(«yeni¦next») != round(«aci¦angle»[i])) «oynadi¦moved» = true;
    «aci¦angle»[i] = «yeni¦next»;
    servo[i].write(round(«yeni¦next»));
  }
  if («oynadi¦moved») {
    Serial.print("«sag_sol¦pan»:");
    Serial.print(«aci¦angle»[0], 0);
    Serial.print(" «yukari_asagi¦tilt»:");
    Serial.println(«aci¦angle»[1], 0);
  }
}
