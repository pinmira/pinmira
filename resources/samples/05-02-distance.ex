name: «Uzaklik_Olcme¦Distance»
title: «Ses dalgasıyla uzaklık ölç¦Measure distance with sound»
cat: sensors
parts: «HC-SR04 ultrasonik algılayıcı¦HC-SR04 ultrasonic sensor»
wiring: «VCC → 5V, TRIG → pin 7, ECHO → pin 6, GND → GND. Üç uçlu (tek telli) algılayıcıda SIG → pin 7¦VCC → 5V, TRIG → pin 7, ECHO → pin 6, GND → GND. With a three-pin (single wire) sensor SIG → pin 7»
about: «Kısa bir ses gönderir ve yankının dönüş süresini ölçer. Ses gidip geldiği için süre ikiye bölünür.¦Sends a short sound and times the echo. The sound travels there and back, so the time is halved.»
try: «Uzaklığı 10 cm ile 1 m arasında değiştir ve grafikten izle. 3,3 V kartlarda ECHO için gerilim bölücü kullan.¦Change the distance between 10 cm and 1 m and watch the plot. On 3.3 V boards, use a voltage divider for ECHO.»
---
const int TRIG = 7, ECHO = 6;  // «Üç uçlu algılayıcıda ikisine de 7 yaz: aynı tel önce söyler, sonra dinler.¦With a three-pin sensor write 7 for both: the same wire speaks first and listens afterwards.»

void setup() {
  Serial.begin(115200);
}

void loop() {
  digitalWrite(TRIG, LOW);
  pinMode(TRIG, OUTPUT);
  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);
  pinMode(ECHO, INPUT);  // «Aynı pinse burada teli bırakır; bırakmazsa yankı duyulmaz.¦If it is the same pin, this lets go of the wire; otherwise the echo would not be heard.»

  unsigned long us = pulseIn(ECHO, HIGH, 25000);  // «Yaklaşık 4 m'den uzağını bekleme.¦Do not wait for more than about 4 m.»
  if (us == 0) {
    Serial.println("«yanki yok¦no echo»");
  } else {
    // «Ses 20 °C'de saniyede 343 m gider: 1 cm için yaklaşık 29,15 µs.¦Sound travels 343 m per second at 20 °C: about 29.15 µs per cm.»
    Serial.print("cm:");
    Serial.println(us / 2 / 29.15, 1);
  }
  delay(100);
}
