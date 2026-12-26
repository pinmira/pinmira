name: «Geri_Sayim¦Countdown»
title: «Hızlanan geri sayım¦Countdown that speeds up»
cat: basics
parts: «Aktif buzzer, düğme¦Active buzzer, push button»
wiring: «Pin 8 → buzzer → GND, pin 2 → düğme → GND¦Pin 8 → buzzer → GND, pin 2 → button → GND»
about: «Düğmeye basınca 10'dan geriye sayar. Aralık her adımda yüzde 15 kısalır: sabit bir miktar çıkarmak yerine çarpmak, gerilimin düzgün artmasını sağlar ve aralık hiçbir zaman eksiye düşmez.¦Press the button and it counts down from 10. The gap shrinks by 15 percent at every step: multiplying instead of taking off a fixed amount makes the tension rise evenly, and the gap can never fall below zero.»
try: «Döngüdeki int yerine byte yaz: byte eksi olamadığı için i >= 0 hep doğrudur ve sayım 0'dan sonra 255 ile sürer.¦Write byte instead of int in the loop: a byte cannot be negative, so i >= 0 is always true and the count goes on with 255 after 0.»
---
const int BUZZER = 8, «DUGME¦BUTTON» = 2;

void bip(int «sure¦length») {
  digitalWrite(BUZZER, HIGH);
  digitalWrite(LED_BUILTIN, HIGH);
  delay(«sure¦length»);
  digitalWrite(BUZZER, LOW);
  digitalWrite(LED_BUILTIN, LOW);
}

void setup() {
  pinMode(BUZZER, OUTPUT);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
  Serial.println("«Baslatmak icin dugmeye bas¦Press the button to start»");
}

void loop() {
  if (digitalRead(«DUGME¦BUTTON») == HIGH) return;

  float «aralik¦gap» = 1000;  // ms
  for (int i = 10; i >= 0; i--) {
    Serial.println(i);
    bip(40);
    delay(«aralik¦gap»);
    «aralik¦gap» *= 0.85;  // «%15 daha kısa¦15 % shorter»
  }
  bip(1500);
  Serial.println("«Bitti!¦Time is up!»");
}
