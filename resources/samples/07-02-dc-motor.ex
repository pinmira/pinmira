name: «DC_Motor¦DC_Motor»
title: «DC motor: hız ve yön¦DC motor: speed and direction»
cat: motors
parts: «L298N ya da TB6612 sürücü, DC motor, ayrı motor beslemesi¦L298N or TB6612 driver, DC motor, separate motor supply»
wiring: «Pin 9 → ENA/PWMA, pin 7 → IN1, pin 8 → IN2. Sürücü, kart ve beslemenin GND'leri birleşik.¦Pin 9 → ENA/PWMA, pin 7 → IN1, pin 8 → IN2. Connect the GND of driver, board and supply.»
about: «Motor doğrudan pine bağlanmaz; pin yeterli akım veremez ve bozulur. Hız yavaş artırılır, yön değişmeden önce durulur.¦Never connect a motor to a pin: it cannot give enough current and breaks. The speed rises slowly and the motor stops before it turns the other way.»
try: «Monitörden -255 ile 255 arasında bir sayı gönder. Telefondan çıkan 3 V'luk titreşim motoru da böyle sürülür: 5 V'luk beslemede 150'yi (ortalama 3 V) geçme.¦Send a number between -255 and 255 from the monitor. The 3 V vibration motor of an old phone is driven in the same way: with a 5 V supply do not go above 150 (3 V on average).»
---
const int PWM_PIN = 9, IN1 = 7, IN2 = 8;
int «hiz¦speed» = 0, «hedef¦target» = 0;

void «sur¦drive»(int v) {
  digitalWrite(IN1, v > 0 ? HIGH : LOW);
  digitalWrite(IN2, v < 0 ? HIGH : LOW);
  analogWrite(PWM_PIN, abs(v));
}

void setup() {
  pinMode(PWM_PIN, OUTPUT);
  pinMode(IN1, OUTPUT);
  pinMode(IN2, OUTPUT);
  Serial.begin(115200);
  Serial.setTimeout(20);
}

void loop() {
  if (Serial.available()) {
    int c = Serial.peek();
    if (c == '-' || isDigit(c)) {
      int v = Serial.parseInt();  // «Önce değişkene al: constrain() içine yazılan okuma Uno'da üç kez yapılır ve sayı kaybolur.¦Into a variable first: inside constrain() an Uno would read three times and lose the number.»
      «hedef¦target» = constrain(v, -255, 255);
    } else {
      Serial.read();
    }
  }
  if («hiz¦speed» != «hedef¦target») «hiz¦speed» += «hedef¦target» > «hiz¦speed» ? 1 : -1;  // «Sıfırdan geçerek döner.¦Passes through zero when it turns.»
  «sur¦drive»(«hiz¦speed»);
  delay(4);
}
