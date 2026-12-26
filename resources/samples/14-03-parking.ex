name: «Park_Yardimcisi¦Parking_Helper»
title: «Park yardımcısı¦Parking helper»
cat: projects
parts: «HC-SR04 ultrasonik algılayıcı, pasif buzzer, 220 Ω direnç¦HC-SR04 ultrasonic sensor, passive buzzer, 220 Ω resistor»
wiring: «VCC → 5V, TRIG → pin 7, ECHO → pin 6, GND → GND. Pin 8 → 220 Ω direnç → buzzer → GND¦VCC → 5V, TRIG → pin 7, ECHO → pin 6, GND → GND. Pin 8 → 220 Ω resistor → buzzer → GND»
about: «Yaklaştıkça bipler sıklaşır, 20 cm'den yakında ses kesintisiz olur. Ölçmek ve ses çıkarmak birbirini beklemez: bir sonraki bipin zamanı, en son ölçülen uzaklığa göre her an yeniden hesaplanır.¦The closer you get, the faster it beeps, and below 20 cm the sound is continuous. Measuring and beeping do not wait for each other: the time of the next beep always follows the latest distance.»
try: «Elini yavaşça yaklaştır. Yumuşak bir kumaşla da dene: sesi yutar ve yankı kaybolabilir.¦Move your hand slowly closer. Try soft cloth as well: it swallows sound and the echo may get lost.»
---
const int TRIG = 7, ECHO = 6, BUZZER = 8;
const int «UZAK¦FAR» = 100, «DUR¦STOP» = 20;  // cm
int «uzaklik¦distance» = -1;                  // «-1: yankı yok¦-1: no echo»

int «olc¦measure»() {
  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);
  unsigned long us = pulseIn(ECHO, HIGH, 12000);  // «2 m'den ötesi gerekmez; kısa bekleyince bipler gecikmez.¦Nothing beyond 2 m is needed, and a short wait keeps the beeps on time.»
  return us ? us / 58 : -1;                       // «Gidiş ve dönüş: cm başına yaklaşık 58 µs¦There and back: about 58 µs per cm»
}

void «sesVer¦beep»(int cm) {
  static unsigned long «son¦last» = 0;
  static bool «surekli¦continuous» = false;
  bool «dur¦stop» = cm >= 0 && cm <= «DUR¦STOP»;

  if («dur¦stop» != «surekli¦continuous») {  // «Kesintisiz ses yalnız bir kez başlatılır ve bir kez susturulur.¦The continuous sound is started once and stopped once.»
    «surekli¦continuous» = «dur¦stop»;
    if («dur¦stop») tone(BUZZER, 1500);
    else noTone(BUZZER);
  }
  if («dur¦stop» || cm < 0 || cm > «UZAK¦FAR») return;

  unsigned long «aralik¦interval» = map(cm, «DUR¦STOP», «UZAK¦FAR», 120, 1000);
  if (millis() - «son¦last» >= «aralik¦interval») {
    «son¦last» = millis();
    tone(BUZZER, 1500, 60);
  }
}

void setup() {
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);
  pinMode(BUZZER, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static unsigned long «sonOlcum¦lastMeasure» = 0, «sonYazi¦lastPrint» = 0;
  if (millis() - «sonOlcum¦lastMeasure» >= 60) {  // «Önceki sesin yankısı bu arada söner.¦The echo of the last sound fades in this time.»
    «sonOlcum¦lastMeasure» = millis();
    «uzaklik¦distance» = «olc¦measure»();
  }
  «sesVer¦beep»(«uzaklik¦distance»);

  if (millis() - «sonYazi¦lastPrint» >= 500) {
    «sonYazi¦lastPrint» = millis();
    if («uzaklik¦distance» < 0) {
      Serial.println("«yanki yok: 2 m icinde engel yok ya da algilayici bagli degil¦no echo: nothing within 2 m, or the sensor is not connected»");
    } else {
      Serial.print("cm:");
      Serial.println(«uzaklik¦distance»);
    }
  }
}
