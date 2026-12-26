name: «Step_Saat_Ibresi¦Stepper_Clock_Hand»
title: «Step motorla saniye ibresi¦Second hand with a stepper motor»
cat: motors
parts: «28BYJ-48 motor, ULN2003 sürücü kartı, motor için 5 V besleme¦28BYJ-48 motor, ULN2003 driver board, 5 V supply for the motor»
wiring: «IN1-IN4 → pin 8-11. Sürücünün + ucu → 5 V besleme, - ucu → beslemenin ve kartın GND'si¦IN1 to IN4 → pins 8 to 11. + of the driver → 5 V supply, - → GND of the supply and the board»
about: «Bir tur 4096 adımdır, 60'a tam bölünmez: saniyede 68,27 adım gerekir. Her saniye 68 adım atsan ibre bir saatte 84 derece geri kalır. Program bunun yerine her saniye nerede olması gerektiğini baştan hesaplar; yuvarlama hatası böylece hiç birikmez.¦One turn has 4096 steps, which cannot be divided evenly by 60: it takes 68.27 steps a second. With 68 steps every second, the hand would be 84 degrees behind after an hour. The program works out afresh each second where the hand should be, so rounding errors never add up.»
try: «TUR değerini 3600 yaparak dakika ibresi yap: her saniye 1 ya da 2 adım atılır ve yine tam saatinde yukarıdadır.¦Set TURN to 3600 to get a minute hand: it takes 1 or 2 steps a second and still points up exactly on the hour.»
---
const byte PINS[] = {8, 9, 10, 11};
const byte «SIRA¦ORDER»[8] = {0b0001, 0b0011, 0b0010, 0b0110, 0b0100, 0b1100, 0b1000, 0b1001};
const long «ADIM¦STEPS» = 4096;       // «Bir turdaki yarım adım¦Half steps per turn»
const unsigned long «TUR¦TURN» = 60;  // «Bir tur kaç saniye sürsün¦How many seconds a turn takes»

long «konum¦position» = 0;  // «Şimdiye kadar atılan adım¦Steps taken so far»

void «birAdim¦oneStep»() {
  «konum¦position»++;
  for (int k = 0; k < 4; k++) digitalWrite(PINS[k], bitRead(«SIRA¦ORDER»[«konum¦position» & 7], k));
  delayMicroseconds(1500);
}

void setup() {
  for (byte p : PINS) pinMode(p, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static unsigned long «onceki¦last» = 0;
  unsigned long s = millis() / 1000;
  if (s == «onceki¦last») return;
  «onceki¦last» = s;

  // «Tam turlar ayrı hesaplanır ki çarpma taşmasın.¦Whole turns are worked out separately, so the product cannot overflow.»
  long «hedef¦target» = s / «TUR¦TURN» * «ADIM¦STEPS» + s % «TUR¦TURN» * «ADIM¦STEPS» / «TUR¦TURN»;
  int «atilan¦taken» = «hedef¦target» - «konum¦position»;
  while («konum¦position» < «hedef¦target») «birAdim¦oneStep»();
  for (byte p : PINS) digitalWrite(p, LOW);  // «Dişliler ibreyi tutar; motor dinlenirken ısınmasın.¦The gears hold the hand; the motor stays cool while resting.»

  Serial.print(s);
  Serial.print(" s: ");
  Serial.print(«atilan¦taken»);
  Serial.print(" «adim, toplam¦steps, total» ");
  Serial.println(«konum¦position»);
}
