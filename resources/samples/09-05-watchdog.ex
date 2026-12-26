name: «Bekci_Kopegi¦Watchdog»
title: «Kilitlenince kendini başlat (watchdog)¦Restart after a lock-up (watchdog)»
cat: design
boards: avr
about: «Watchdog, program iki saniye boyunca “iyiyim” demezse kartı yeniden başlatır. Uzakta çalışan cihazlar için önemlidir.¦The watchdog restarts the board when the program has not said “I am fine” for two seconds. Important for devices that run far away.»
try: «Monitörden k gönder: program kilitlenir, iki saniye sonra kart yeniden başlar.¦Send k from the monitor: the program locks up and two seconds later the board starts again.»
---
#include <avr/wdt.h>

void setup() {
  MCUSR = 0;      // «Bekçinin “ben ısırdım” işareti dururken kapatma işe yaramaz.¦While the mark “the watchdog did it” is set, it cannot be switched off.»
  wdt_disable();  // «Yeniden başlayınca hemen kapat, yoksa döngüye girebilir.¦Switch it off first after a restart, or it may loop.»
  Serial.begin(115200);
  Serial.println("«basladi¦started»");
  wdt_enable(WDTO_2S);
}

void loop() {
  wdt_reset();  // «İyiyim.¦I am fine.»
  if (Serial.read() == 'k') {
    Serial.println("«kilitlendi...¦locked up...»");
    Serial.flush();
    while (true) {}
  }
  delay(100);
}
