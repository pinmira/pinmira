name: «Derin_Uyku_Olcum¦Deep_Sleep_Log»
title: «Uyu, on dakikada bir ölç (derin uyku)¦Sleep and measure every ten minutes (deep sleep)»
cat: network
boards: esp8266,esp32
parts: «Bir kablo (yalnız ESP8266)¦One wire (ESP8266 only)»
wiring: «ESP8266: yüklemeden sonra D0 → RST. ESP32'de kablo gerekmez¦ESP8266: D0 → RST, after uploading. An ESP32 needs no wire»
about: «Derin uykuda işlemci kapanır ve uyanış aslında yeni bir açılıştır: program hep setup() ile başlar. Yalnız RTC belleği yaşar; ölçümler orada birikir ve en çok akım çeken WiFi saatte bir kez gerekir.¦In deep sleep the processor is off, and waking up is really a new start: the program always begins at setup(). Only the RTC memory stays alive; readings pile up there, and WiFi, which uses the most current, is needed only once an hour.»
try: «ARALIK değerini 10 saniye yap ve altıncı uyanışta altı ölçümün birden yazıldığını gör. Akım ölçersen unutma: karttaki LED ile USB çipi uykuda da akım çeker.¦Set PERIOD to 10 seconds and see six readings printed together at the sixth wake-up. If you measure the current, remember that the LED and USB chip of the board use some even in sleep.»
---
#ifdef ESP32
#include <esp_sleep.h>
#endif

const uint64_t «ARALIK¦PERIOD» = 10ULL * 60 * 1000000;  // µs
const uint32_t N = 6, «IMZA¦MARK» = 0x4B415254;

struct «Bellek¦Memory» {  // «Boyu 4'ün katı olmalı.¦Its size must be a multiple of 4.»
  uint32_t «imza¦mark», «uyanis¦wakeUps»;
  uint32_t «olcum¦readings»[N];
};
#ifdef ESP32
RTC_DATA_ATTR «Bellek¦Memory» «b¦m»;
void «yukle¦load»() {}
void «sakla¦store»() {}
#else
«Bellek¦Memory» «b¦m»;
void «yukle¦load»() { ESP.rtcUserMemoryRead(0, (uint32_t *)&«b¦m», sizeof(«b¦m»)); }
void «sakla¦store»() { ESP.rtcUserMemoryWrite(0, (uint32_t *)&«b¦m», sizeof(«b¦m»)); }
#endif

void «gonder¦sendAll»() {
  // «WiFi'yi yalnız burada aç ve altı değeri birden sunucuna gönder.¦Switch WiFi on only here and send the six values to your server.»
  Serial.print("«son alti olcum¦last six readings»:");
  for (uint32_t «deger¦value» : «b¦m».«olcum¦readings») Serial.printf(" %lu", (unsigned long)«deger¦value»);
  Serial.println();
}

void «uyu¦sleepNow»() {
  uint64_t «sure¦time» = «ARALIK¦PERIOD» - micros();  // «Uyanık geçen süre düşülür, aralık kaymaz.¦Minus the time spent awake, so the interval does not drift.»
  Serial.flush();
#ifdef ESP32
  esp_deep_sleep(«sure¦time»);
#else
  // «Radyo yalnız sıradaki uyanışta gönderim varsa açılsın.¦Power the radio at the next wake-up only if there is something to send.»
  ESP.deepSleep(«sure¦time», («b¦m».«uyanis¦wakeUps» + 1) % N == 0 ? WAKE_RF_DEFAULT : WAKE_RF_DISABLED);
#endif
}

void setup() {
  Serial.begin(115200);
  «yukle¦load»();
  if («b¦m».«imza¦mark» != «IMZA¦MARK») {  // «Elektrik kesildiyse bu bellekte rastgele değerler vardır.¦After a power cut this memory holds random values.»
    «b¦m» = {};
    «b¦m».«imza¦mark» = «IMZA¦MARK»;
  }
  «b¦m».«olcum¦readings»[«b¦m».«uyanis¦wakeUps» % N] = analogRead(A0);
  «b¦m».«uyanis¦wakeUps»++;
  Serial.printf("\n«uyanis¦wake-up» %lu\n", (unsigned long)«b¦m».«uyanis¦wakeUps»);
  if («b¦m».«uyanis¦wakeUps» % N == 0) «gonder¦sendAll»();
  «sakla¦store»();
  «uyu¦sleepNow»();
}

void loop() {}  // «Buraya hiç gelinmez.¦Never reached.»
