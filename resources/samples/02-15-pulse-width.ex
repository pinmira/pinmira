name: «Darbe_Genisligi¦Pulse_Width»
title: «Darbe genişliğini ölç¦Measure pulse width»
cat: digital
boards: avr,pico
parts: «Potansiyometre, bir jumper kablo¦Potentiometer, one jumper wire»
wiring: «Pin 9 → kablo → pin 7. Potansiyometrenin ortası → A0, uçları 5V (3,3 V kartta 3,3V) ve GND¦Pin 9 → wire → pin 7. Middle of the potentiometer → A0, ends to 5V (3.3V on a 3.3 V board) and GND»
about: «pulseIn() bir pinin kaç mikrosaniye 1 ya da 0 kaldığını ölçer. İkisi bilinince PWM'in hem doluluk oranı hem frekansı çıkar. Kart burada kendi PWM'ini ölçer; başka bir cihazın sinyalini de aynı yolla ölçersin.¦pulseIn() measures for how many microseconds a pin stays 1 or 0. With both of them you know the duty and the frequency of a PWM signal. Here the board measures its own PWM; the signal of another device is measured in the same way.»
try: «Potansiyometreyi sonuna kadar çevir: sinyal artık hiç değişmez, pulseIn() de darbe bulamaz. Program bu durumu pine bakarak ayırt eder.¦Turn the knob all the way: the signal no longer changes, so pulseIn() finds no pulse. The program looks at the pin itself to tell these cases apart.»
---
const int «CIKIS¦OUT» = 9, «GIRIS¦IN» = 7;
const unsigned long «BEKLE¦WAIT» = 25000;  // «µs. pulseIn() darbe gelmezse en çok bu kadar bekler, sonra 0 verir.¦µs. Without a pulse, pulseIn() waits this long at most and then returns 0.»

void setup() {
  pinMode(«CIKIS¦OUT», OUTPUT);
  pinMode(«GIRIS¦IN», INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  int «ayar¦setting» = analogRead(A0) / 4;
  analogWrite(«CIKIS¦OUT», «ayar¦setting»);
  delay(20);

  unsigned long «yuksek¦high» = pulseIn(«GIRIS¦IN», HIGH, «BEKLE¦WAIT»);
  unsigned long «dusuk¦low» = pulseIn(«GIRIS¦IN», LOW, «BEKLE¦WAIT»);

  if («yuksek¦high» == 0 || «dusuk¦low» == 0) {
    bool «sabit¦level» = digitalRead(«GIRIS¦IN»);
    // «Pin 9 sürekli 0 ya da 1 ise pin 7 de aynısını okumalı.¦If pin 9 is always 0 or always 1, pin 7 must read the same.»
    if («ayar¦setting» != («sabit¦level» ? 255 : 0)) Serial.println("«Darbe yok: pin 9 ile pin 7 arasindaki kabloyu tak¦No pulses: connect the wire from pin 9 to pin 7»");
    else Serial.println(«sabit¦level» ? "«surekli 1 (%100)¦always 1 (100 %)»" : "«surekli 0 (%0)¦always 0 (0 %)»");
  } else {
    unsigned long «periyot¦period» = «yuksek¦high» + «dusuk¦low»;
    Serial.print("«ayar¦set»:");
    Serial.print(«ayar¦setting» * 100.0 / 255, 1);
    Serial.print(" «olculen¦measured»:");
    Serial.print(«yuksek¦high» * 100.0 / «periyot¦period», 1);
    Serial.print(" us:");
    Serial.print(«yuksek¦high»);
    Serial.print(" hz:");
    Serial.println(1000000.0 / «periyot¦period», 0);
  }
  delay(250);
}
