name: «Renk_Cemberi¦Colour_Wheel»
title: «RGB LED ile renk çemberi (HSV)¦Colour wheel with an RGB LED (HSV)»
cat: analog
boards: avr,pico
parts: «Ortak katotlu RGB LED, 3 adet 220 Ω direnç¦Common-cathode RGB LED, 3 resistors of 220 Ω»
wiring: «Pin 9, 10, 11 → direnç → kırmızı, yeşil, mavi ayak. Uzun ayak → GND. Ortak anotlu LED'de uzun ayak → 5V (3,3 V'luk kartta 3.3V) ve ORTAK_ANOT = true¦Pins 9, 10, 11 → resistor → red, green, blue leg. Long leg → GND. With a common-anode LED: long leg → 5V (3.3V on a 3.3 V board) and COMMON_ANODE = true»
about: «Kırmızı, yeşil ve mavi ile “biraz daha turuncu” demek zordur. HSV'de renk 0-359 arası bir açıdır; doygunluk ve parlaklık ayrı sayılardır. Fonksiyon bunları LED'in üç rengine çevirir.¦It is hard to say “a bit more orange” in red, green and blue. In HSV the colour is an angle from 0 to 359; saturation and brightness are numbers of their own. The function turns them into the three colours of the LED.»
try: «Grafiği aç: üç rengin sırayla yükselip inişini gör. Doygunluğu 255 yerine 120 yap: renkler pastele döner.¦Open the plotter and see the three colours rise and fall in turn. Use 120 instead of 255 for the saturation: the colours turn pastel.»
---
const int R = 9, G = 10, B = 11;
const bool «ORTAK_ANOT¦COMMON_ANODE» = false;  // «true: pin LOW iken yanar, değerler tersine çevrilir.¦true: lit while the pin is LOW, so the values are turned round.»

// «renk: 0 kırmızı, 60 sarı, 120 yeşil, 180 camgöbeği, 240 mavi, 300 mor. doygunluk ve parlaklik: 0 ... 255¦hue: 0 red, 60 yellow, 120 green, 180 cyan, 240 blue, 300 magenta. saturation and value: 0 ... 255»
void hsv(int «renk¦hue», byte «doygunluk¦saturation», byte «parlaklik¦value», byte «cikis¦out»[3]) {
  byte «ust¦high» = «parlaklik¦value»;
  byte «alt¦low» = (long)«parlaklik¦value» * (255 - «doygunluk¦saturation») / 255;
  byte «artan¦rising» = «alt¦low» + (long)(«ust¦high» - «alt¦low») * («renk¦hue» % 60) / 60;
  byte «azalan¦falling» = «ust¦high» - («artan¦rising» - «alt¦low»);
  // «Çemberin her altıda birinde bir renk tam, biri en azda, biri değişiyor.¦In each sixth of the wheel one colour is full, one is lowest and one is changing.»
  const byte «dilim¦slice»[6][3] = {
    {«ust¦high», «artan¦rising», «alt¦low»}, {«azalan¦falling», «ust¦high», «alt¦low»}, {«alt¦low», «ust¦high», «artan¦rising»},
    {«alt¦low», «azalan¦falling», «ust¦high»}, {«artan¦rising», «alt¦low», «ust¦high»}, {«ust¦high», «alt¦low», «azalan¦falling»}
  };
  memcpy(«cikis¦out», «dilim¦slice»[«renk¦hue» / 60 % 6], 3);
}

void setup() {
  Serial.begin(115200);
  pinMode(R, OUTPUT);
  pinMode(G, OUTPUT);
  pinMode(B, OUTPUT);
}

void loop() {
  static int «renk¦hue» = 0;
  byte rgb[3];
  hsv(«renk¦hue», 255, 255, rgb);
  const int pin[] = {R, G, B};
  for (byte i = 0; i < 3; i++) analogWrite(pin[i], «ORTAK_ANOT¦COMMON_ANODE» ? 255 - rgb[i] : rgb[i]);

  Serial.print("R:");
  Serial.print(rgb[0]);
  Serial.print(" G:");
  Serial.print(rgb[1]);
  Serial.print(" B:");
  Serial.println(rgb[2]);
  «renk¦hue» = («renk¦hue» + 3) % 360;
  delay(50);
}
