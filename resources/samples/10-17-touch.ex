name: «Dokunmatik_Pin¦Touch_Pins»
title: «Dokunmatik pinler ve kendini ayarlama¦Touch pins that adjust themselves»
cat: network
boards: esp32
parts: «3 kısa kablo ya da metal parça¦3 short wires or pieces of metal»
wiring: «Pin 4, 13 ve 14'e birer kablo tak, öbür uçları boşta kalsın¦One wire each on pins 4, 13 and 14, with the other ends left open»
about: «Okunan sayı kabloya, neme ve sıcaklığa göre değişir, bu yüzden sabit bir eşik er geç yanılır. Program açılışta boştaki değeri öğrenir, sonra yavaş değişimi izler ve yalnız ani farkı dokunma sayar.¦The number depends on wire, humidity and temperature, so a fixed limit goes wrong sooner or later. The program learns the idle value at the start, follows slow changes and takes only a sudden difference as a touch.»
try: «Kabloya dokunmadan elini yaklaştır, sonra kabloyu yalıtkan bant üstünden tut. DOKUN eşiğini düşürüp duyarlığı artır.¦Bring your hand close without touching, then hold the wire through insulating tape. Lower the TOUCH limit to make it more sensitive.»
---
struct «Ped¦Pad» {
  byte pin;
  float «bosta¦idle»;
  bool «dokunuldu¦touched»;
  unsigned long «an¦since»;
};
«Ped¦Pad» «pedler¦pads»[] = {{4, 0, false, 0}, {13, 0, false, 0}, {14, 0, false, 0}};
const float «DOKUN¦TOUCH» = 0.20, «BIRAK¦RELEASE» = 0.10;  // «Boştaki değerden fark: %20 ve %10¦Difference from idle: 20 % and 10 %»

float «ortalama¦average»(byte pin, int n) {
  float t = 0;
  for (int i = 0; i < n; i++) t += touchRead(pin);
  return t / n;
}

void «ayarla¦calibrate»(«Ped¦Pad» &p) {
  p.«bosta¦idle» = max(«ortalama¦average»(p.pin, 50), 1.0f);
  p.«dokunuldu¦touched» = false;
  Serial.printf("pin %d «bosta¦idle» %.0f\n", p.pin, p.«bosta¦idle»);
}

void setup() {
  Serial.begin(115200);
  Serial.println("«ayarlaniyor, dokunma...¦calibrating, do not touch...»");
  delay(500);
  for («Ped¦Pad» &p : «pedler¦pads») «ayarla¦calibrate»(p);
}

void loop() {
  for («Ped¦Pad» &p : «pedler¦pads») {
    float «deger¦value» = «ortalama¦average»(p.pin, 4);
    // «ESP32'de dokununca sayı düşer, S2 ve S3'te artar. Farkın büyüklüğüne bakmak ikisinde de çalışır.¦On an ESP32 a touch lowers the number, on S2 and S3 it raises it. Looking at the size of the change works on both.»
    float «fark¦change» = fabsf(«deger¦value» - p.«bosta¦idle») / p.«bosta¦idle»;
    bool «simdi¦now» = «fark¦change» > (p.«dokunuldu¦touched» ? «BIRAK¦RELEASE» : «DOKUN¦TOUCH»);  // «İki eşik titremeyi önler.¦Two limits stop it from flickering.»
    if («simdi¦now» != p.«dokunuldu¦touched») {
      p.«dokunuldu¦touched» = «simdi¦now»;
      p.«an¦since» = millis();
      Serial.printf("pin %d %s (%%%.0f)\n", p.pin, «simdi¦now» ? "«dokunuldu¦touched»" : "«birakildi¦released»", «fark¦change» * 100);
    }
    if (!p.«dokunuldu¦touched») p.«bosta¦idle» += («deger¦value» - p.«bosta¦idle») * 0.01f;  // «Yavaş değişimi izle.¦Follow the slow changes.»
    else if (millis() - p.«an¦since» > 30000) «ayarla¦calibrate»(p);  // «30 saniye süren bir dokunma büyük olasılıkla dokunma değildir.¦A touch of 30 seconds is probably not a touch.»
  }
  delay(20);
}
