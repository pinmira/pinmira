name: «Cekirdekler_Arasi_Kilit¦Lock_Between_Cores»
title: «İki çekirdek aynı veriye dokunursa (mutex)¦When both cores touch the same data (mutex)»
cat: pico
boards: pico
about: «İkinci çekirdek iki sayıyı hep birlikte artırır; ikisi her zaman eşit olmalıdır. Kilit olmayınca birinci çekirdek arada bir yarım kalmış veriyi okur: biri artmış, öteki daha artmamıştır. Program her beş saniyede kilidi açıp kapatır ve hataları sayar.¦The second core always raises two numbers together, so they should always be equal. Without a lock, the first core now and then reads the data half done: one number raised, the other not yet. Every five seconds the program switches the lock on or off and counts the errors.»
try: «Kilitli sürede bile delay() koyup kilidi uzun tut ve öteki çekirdeğin nasıl yavaşladığını gör. Simülatörde ikinci çekirdek olmadığı için program orada başlamaz; gerçek kart gerekir.¦Put a delay() inside the locked part and see how it slows the other core down. The simulator has no second core and the program does not start there; it needs a real board.»
---
#include <pico/mutex.h>

auto_init_mutex(«kilit¦lock»);
volatile bool «kilitli¦useLock» = true;
volatile uint32_t «sol¦left» = 0, «sag¦right» = 0;

void setup() {
  Serial.begin(115200);
}

void loop() {  // «1. çekirdek: okur ve karşılaştırır.¦First core: reads and compares.»
  static uint32_t «okuma¦reads» = 0, «hata¦errors» = 0;
  static unsigned long «son¦last» = 0;
  bool k = «kilitli¦useLock»;
  if (k) mutex_enter_blocking(&«kilit¦lock»);  // «Öteki çekirdek içerideyse çıkmasını bekler.¦Waits while the other core is inside.»
  uint32_t a = «sol¦left», b = «sag¦right»;
  if (k) mutex_exit(&«kilit¦lock»);            // «Kilidi elden geldiğince kısa tut.¦Hold the lock as briefly as possible.»
  «okuma¦reads»++;
  if (a != b) «hata¦errors»++;

  if (millis() - «son¦last» < 5000) return;
  «son¦last» = millis();
  Serial.printf("«kilit %s: %lu okuma, %lu yarim veri¦lock %s: %lu reads, %lu half done»\n", k ? "«acik¦on»" : "«yok¦off»", (unsigned long)«okuma¦reads», (unsigned long)«hata¦errors»);
  «kilitli¦useLock» = !k;
  delay(1);  // «Öteki çekirdek de yeni kurala geçsin.¦Lets the other core switch to the new rule too.»
  «okuma¦reads» = «hata¦errors» = 0;
}

void loop1() {  // «2. çekirdek: iki sayıyı birlikte artırır.¦Second core: raises both numbers together.»
  bool k = «kilitli¦useLock»;
  if (k) mutex_enter_blocking(&«kilit¦lock»);
  «sol¦left» = «sol¦left» + 1;
  «sag¦right» = «sag¦right» + 1;
  if (k) mutex_exit(&«kilit¦lock»);
  delayMicroseconds(3);
}
