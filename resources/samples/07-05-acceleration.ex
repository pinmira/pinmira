name: «Ivmeli_Step_Motor¦Stepper_Acceleration»
title: «Step motoru ivmeyle sür¦Stepper motor with acceleration»
cat: motors
boards: avr
lib: AccelStepper
parts: «NEMA 17 step motor, A4988 sürücü, 100 µF kondansatör, 12 V motor beslemesi¦NEMA 17 stepper motor, A4988 driver, 100 µF capacitor, 12 V motor supply»
wiring: «STEP → pin 5, DIR → pin 4, ENABLE → GND, VDD → 5V, RESET ile SLEEP birbirine. VMOT → 12 V, kondansatör VMOT ile GND arasında. Beslemenin, sürücünün ve kartın GND'leri birleşik. Motorun iki bobini → 1A-1B ve 2A-2B. Önce sürücüdeki vidayla akımı motora göre ayarla; besleme açıkken motoru sökme.¦STEP → pin 5, DIR → pin 4, ENABLE → GND, VDD → 5V, RESET to SLEEP. VMOT → 12 V, capacitor between VMOT and GND. Connect the GND of supply, driver and board. The two coils of the motor → 1A-1B and 2A-2B. First set the current for your motor with the screw on the driver; never unplug the motor while the supply is on.»
about: «Duran bir motor birden hızlı dönemez: adım kaçırır ve yalnız titrer. Bu yüzden hız yavaşça artar ve hedefe gelmeden önce yavaşça azalır. Kısa yolda en yüksek hıza hiç ulaşılmaz.¦A motor at rest cannot turn fast at once: it loses steps and only shakes. So the speed rises gradually and falls again before the target. On a short way the top speed is never reached.»
try: «IVME değerini 50000 yap: gerçek motor kalkışta titrer ve yerini şaşırır.¦Set ACCELERATION to 50000: a real motor shakes at the start and loses its position.»
---
#include <AccelStepper.h>

AccelStepper motor(AccelStepper::DRIVER, 5, 4);  // STEP, DIR
const float «HIZ¦SPEED» = 800;          // «Saniyede adım; 200 adımlı motorda 4 tur¦Steps per second; 4 turns with a 200-step motor»
const float «IVME¦ACCELERATION» = 800;  // «Hız her saniye bu kadar artar.¦The speed grows by this much every second.»

const long «HEDEF¦TARGET»[] = {2000, 2100, 0};  // «Uzun yol, kısa yol, başa dönüş¦A long way, a short one, back to the start»
int «sira¦index» = 0;
unsigned long «kalkis¦started»;
long «nereden¦from»;

void «yolaCik¦depart»() {
  «nereden¦from» = motor.currentPosition();
  «kalkis¦started» = millis();
  motor.moveTo(«HEDEF¦TARGET»[«sira¦index»]);
}

void setup() {
  Serial.begin(115200);
  motor.setMaxSpeed(«HIZ¦SPEED»);
  motor.setAcceleration(«IVME¦ACCELERATION»);
  «yolaCik¦depart»();
}

void loop() {
  // «run() zamanı geldiyse tek bir adım atar. Olabildiğince sık çağır ve hareket sürerken delay() kullanma.¦run() makes a single step when it is time. Call it as often as you can, and never use delay() while moving.»
  if (motor.run()) return;

  Serial.print(motor.currentPosition() - «nereden¦from»);
  Serial.print(" «adim¦steps», ");
  Serial.print(millis() - «kalkis¦started»);
  Serial.println(" ms");
  delay(500);  // «Motor duruyor; burada beklemek zararsız.¦The motor is standing, so waiting does no harm here.»
  «sira¦index» = («sira¦index» + 1) % 3;
  «yolaCik¦depart»();
}
