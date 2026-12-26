name: «USB_Fare¦USB_Mouse»
title: «Kart fare olsun: ekran uyumasın¦Be a mouse: keep the screen awake»
cat: pico
boards: pico,leonardo
lib: Mouse
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Uzun bir ölçüm ya da sunum sürerken ekranın kapanmasını önler: düğmeyle açılınca otuz saniyede bir fareyi bir piksel oynatıp geri getirir. Açılışta hiçbir şey yapmaz ve bir saat sonra kendiliğinden durur; fareyi yöneten bir program her zaman kolayca durdurulabilmelidir.¦Keeps the screen on during a long measurement or a talk: switched on with the button, it moves the mouse by one pixel every thirty seconds and back again. It does nothing at the start and stops by itself after an hour; a program that controls the mouse must always be easy to stop.»
try: «Bir piksel yerine fareye küçük bir daire çizdir: 36 adımda cos() ve sin() ile.¦Instead of one pixel, let the mouse draw a small circle: 36 steps with cos() and sin().»
---
#include <Mouse.h>

const int «DUGME¦BUTTON» = 2;
const unsigned long «ARALIK¦INTERVAL» = 30000, «EN_UZUN¦LONGEST» = 3600000UL;  // ms
bool «calisiyor¦running» = false;
unsigned long «bas¦started» = 0, «son¦last» = 0;

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Mouse.begin();
}

void loop() {
  static bool «onceki¦before» = false;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«onceki¦before») {
    «calisiyor¦running» = !«calisiyor¦running»;
    «bas¦started» = «son¦last» = millis();
  }
  «onceki¦before» = «basili¦pressed»;

  if («calisiyor¦running» && millis() - «bas¦started» >= «EN_UZUN¦LONGEST») «calisiyor¦running» = false;
  if («calisiyor¦running» && millis() - «son¦last» >= «ARALIK¦INTERVAL») {
    «son¦last» += «ARALIK¦INTERVAL»;
    Mouse.move(1, 0);
    delay(20);
    Mouse.move(-1, 0);  // «İmleç yerinde kalır.¦The pointer stays where it was.»
  }
  digitalWrite(LED_BUILTIN, «calisiyor¦running» ? HIGH : LOW);
  delay(20);  // «Düğme titreşimini atlar.¦Skips the bounce of the button.»
}
