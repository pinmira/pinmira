name: «Step_Motor¦Stepper»
title: «Step motor¦Stepper motor»
cat: motors
parts: «28BYJ-48 motor, ULN2003 sürücü kartı¦28BYJ-48 motor, ULN2003 driver board»
wiring: «IN1-IN4 → pin 8-11, sürücünün + ucu → 5V, - ucu → GND¦IN1 to IN4 → pins 8 to 11, + of the driver → 5V, - → GND»
about: «Bobinler belirli bir sırayla açılınca motor adım adım döner. Yarım adımla bir tur 4096 adımdır.¦Switching the coils in a fixed order turns the motor step by step. With half steps, one turn is 4096 steps.»
try: «don(4096) yerine don(1024) yaz: çeyrek tur.¦Write turn(1024) instead of turn(4096): a quarter turn.»
---
const byte PINS[] = {8, 9, 10, 11};
const byte «SIRA¦ORDER»[8] = {0b0001, 0b0011, 0b0010, 0b0110, 0b0100, 0b1100, 0b1000, 0b1001};
int «evre¦phase» = 0;

void setup() {
  for (byte p : PINS) pinMode(p, OUTPUT);
}

void «don¦turn»(long «adim¦steps») {
  int «yon¦way» = «adim¦steps» > 0 ? 1 : -1;
  for (long i = 0; i < abs(«adim¦steps»); i++) {
    «evre¦phase» = («evre¦phase» + «yon¦way» + 8) % 8;
    for (int k = 0; k < 4; k++) digitalWrite(PINS[k], bitRead(«SIRA¦ORDER»[«evre¦phase»], k));
    delayMicroseconds(1200);  // «Daha kısası adım kaçırabilir.¦Shorter times can lose steps.»
  }
  for (byte p : PINS) digitalWrite(p, LOW);  // «Dururken akımı kes, motor ısınmasın.¦No current while standing, so the motor stays cool.»
}

void loop() {
  «don¦turn»(4096);
  delay(500);
  «don¦turn»(-4096);
  delay(500);
}
