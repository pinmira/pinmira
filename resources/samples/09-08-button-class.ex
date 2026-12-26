name: «Dugme_Sinifi¦Button_Class»
title: «Kendi sınıfını yaz: düğme¦Write your own class: a button»
cat: design
parts: «2 düğme¦2 push buttons»
wiring: «Pin 2 → düğme → GND, pin 3 → düğme → GND¦Pin 2 → button → GND, pin 3 → button → GND»
about: «Titreşim süzme ve süre ölçme kendi dosyasında, bir sınıfın içindedir. Ana program kısa kalır ve ikinci düğme bir satırla eklenir; aynı iki dosyayı başka projelere de kopyalayabilirsin.¦Debouncing and timing live in their own files, inside a class. The main program stays short and a second button takes one line; you can copy the same two files into other projects.»
try: «Pin 4'e üçüncü bir düğme ekle. Sonra sınıfa, düğme iki saniye basılı kalınca doğru dönen bir işlev yaz.¦Add a third button on pin 4. Then give the class a function that is true once the button has been held for two seconds.»
---
#include "«dugme¦button».h"

«Dugme¦Button» «arti¦plus»(2), «eksi¦minus»(3);
int «sayi¦number» = 0;

void setup() {
  Serial.begin(115200);
  «arti¦plus».«basla¦begin»();
  «eksi¦minus».«basla¦begin»();
}

void loop() {
  «arti¦plus».«guncelle¦update»();
  «eksi¦minus».«guncelle¦update»();

  if («arti¦plus».«basildi¦pressed»()) Serial.println(++«sayi¦number»);
  if («eksi¦minus».«basildi¦pressed»()) Serial.println(--«sayi¦number»);
  if («arti¦plus».«birakildi¦released»()) {
    Serial.print("«basili kalma suresi (ms)¦held for (ms)»: ");
    Serial.println(«arti¦plus».«sure¦duration»());
  }
}
--- «dugme¦button».h
#pragma once
#include <Arduino.h>

// «GND'ye bağlı bir düğme. loop() içinde önce guncelle() çağrılır, sonra sorular sorulur.¦A button wired to GND. In loop(), call update() first and then ask the questions.»
class «Dugme¦Button» {
 public:
  explicit «Dugme¦Button»(byte pin) : _pin(pin) {}
  void «basla¦begin»();
  void «guncelle¦update»();
  bool «basildi¦pressed»() const { return _«degisti¦changed» && _«basili¦down»; }     // «Yalnız basıldığı turda doğru¦True only in the round of the press»
  bool «birakildi¦released»() const { return _«degisti¦changed» && !_«basili¦down»; }  // «Yalnız bırakıldığı turda doğru¦True only in the round of the release»
  bool «basiliMi¦isDown»() const { return _«basili¦down»; }
  unsigned long «sure¦duration»() const { return _«sure¦duration»; }  // «Son basışın süresi (ms)¦Length of the last press in ms»

 private:  // «Dışarıdan görünmez; bu yüzden ana programı bozmadan değiştirebilirsin.¦Not visible from outside, so you can change it without breaking the main program.»
  static const byte «TITRESIM¦BOUNCE» = 20;  // ms
  byte _pin;
  bool _«basili¦down» = false, _«degisti¦changed» = false;
  unsigned long _«an¦since» = 0, _«sure¦duration» = 0;
};
--- «dugme¦button».cpp
#include "«dugme¦button».h"

// «Pin ayarı kurucuda yapılmaz: genel nesneler, kart hazır olmadan önce kurulur.¦The pin is not set in the constructor: global objects are built before the board is ready.»
void «Dugme¦Button»::«basla¦begin»() {
  pinMode(_pin, INPUT_PULLUP);
}

void «Dugme¦Button»::«guncelle¦update»() {
  _«degisti¦changed» = false;
  bool «simdi¦now» = digitalRead(_pin) == LOW;
  if («simdi¦now» == _«basili¦down» || millis() - _«an¦since» < «TITRESIM¦BOUNCE») return;
  _«degisti¦changed» = true;
  _«basili¦down» = «simdi¦now»;
  if (!_«basili¦down») _«sure¦duration» = millis() - _«an¦since»;
  _«an¦since» = millis();
}
