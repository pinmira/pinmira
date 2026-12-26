name: «Nefes_Alan_LED¦Breathing_LED»
title: «Nefes alan LED (gama tablosu)¦Breathing LED (gamma table)»
cat: analog
boards: avr,pico
parts: «2 LED, 2 adet 220 Ω direnç¦2 LEDs, 2 resistors of 220 Ω»
wiring: «Pin 9 → direnç → LED → GND. Pin 10 → direnç → LED → GND¦Pin 9 → resistor → LED → GND. Pin 10 → resistor → LED → GND»
about: «Göz, ışığı eşit adımlarla görmez: PWM düz artınca LED çabucak parlar ve orada kalmış gibi durur. Gama tablosu bunu dengeler. Ağır pow() hesabı açılışta bir kez yapılır, sonra yalnız tabloya bakılır.¦The eye does not see light in even steps: with a straight PWM the LED gets bright early and then seems to stay there. The gamma table makes up for that. The slow pow() runs once at the start; after that the program only looks things up.»
try: «İki LED'i yan yana koy: 9 düzeltilmiş, 10 düzeltilmemiş. GAMA değerini 1.0 yapınca aynı olurlar.¦Put both LEDs side by side: 9 is corrected, 10 is not. With GAMMA set to 1.0 they are the same.»
---
const float «GAMA¦GAMMA» = 2.2;
const unsigned long «NEFES¦BREATH» = 4000;  // «Bir nefes, milisaniye¦One breath in milliseconds»
byte «tablo¦table»[64];

void setup() {
  Serial.begin(115200);
  pinMode(9, OUTPUT);
  pinMode(10, OUTPUT);
  for (int i = 0; i < 64; i++) «tablo¦table»[i] = pow(i / 63.0, «GAMA¦GAMMA») * 255 + 0.5;
}

void loop() {
  // «0 → 63 → 0: yarısına kadar yüksel, sonra in.¦0 → 63 → 0: rise for one half, then fall.»
  int t = millis() % «NEFES¦BREATH» * 128 / «NEFES¦BREATH»;
  int «seviye¦level» = t < 64 ? t : 127 - t;
  analogWrite(9, «tablo¦table»[«seviye¦level»]);
  analogWrite(10, «seviye¦level» * 255 / 63);

  Serial.print("«gama¦gamma»:");
  Serial.print(«tablo¦table»[«seviye¦level»]);
  Serial.print(" «duz¦straight»:");
  Serial.println(«seviye¦level» * 255 / 63);
  delay(30);
}
