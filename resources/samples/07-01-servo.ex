name: «Servo_Kontrol¦Servo_Control»
title: «Servoyu yumuşak döndür¦Move a servo smoothly»
cat: motors
boards: avr
lib: Servo
parts: «SG90 servo, potansiyometre¦SG90 servo, potentiometer»
wiring: «Servo: turuncu → pin 9, kırmızı → 5V, kahverengi → GND. Potansiyometrenin ortası → A0¦Servo: orange → pin 9, red → 5V, brown → GND. Middle of the potentiometer → A0»
about: «Potansiyometrenin gösterdiği açıya adım adım gider; ani hareket dişlileri ve beslemeyi zorlar.¦Moves step by step to the angle set by the knob; sudden moves strain the gears and the power supply.»
try: «HIZ değerini 1 ve 8 yaparak karşılaştır.¦Compare SPEED 1 and 8.»
---
#include <Servo.h>

const int «HIZ¦SPEED» = 3;  // «Her 20 ms'de en çok bu kadar derece¦At most this many degrees every 20 ms»
Servo servo;
int «aci¦angle» = 90;

void setup() {
  servo.attach(9);
  servo.write(«aci¦angle»);
}

void loop() {
  int «hedef¦target» = map(analogRead(A0), 0, 1023, 0, 180);
  «aci¦angle» += constrain(«hedef¦target» - «aci¦angle», -«HIZ¦SPEED», «HIZ¦SPEED»);
  servo.write(«aci¦angle»);
  delay(20);
}
