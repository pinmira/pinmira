name: «ESP32_Kumanda_Kopyasi¦ESP32_Remote_Copy»
title: «ESP32: Herhangi bir kumandanın tuşunu kopyala (RMT)¦ESP32: Copy a key of any remote control (RMT)»
cat: families
boards: esp32
parts: «3,3 V'luk 38 kHz alıcı (TSOP38238), kızılötesi LED, BC547 transistör, 47 Ω ve 1 kΩ direnç¦3.3 V 38 kHz receiver (TSOP38238), infrared LED, BC547 transistor, 47 Ω and 1 kΩ resistor»
wiring: «Alıcı: OUT → pin 4, VS → 3.3V, GND. Verici: 3.3V → 47 Ω → LED'in uzun bacağı; kısa bacağı → BC547 C; pin 5 → 1 kΩ → B; E → GND¦Receiver: OUT → pin 4, VS → 3.3V, GND. Sender: 3.3V → 47 Ω → long leg of the LED; short leg → BC547 C; pin 5 → 1 kΩ → B; E → GND»
about: «Kumanda, 38 kHz'lik ışığı belli sürelerle yakıp söndürerek konuşur. ESP32'nin RMT birimi bu süreleri mikrosaniye olarak kendisi yazar ve aynı biçimde kendisi gönderir; taşıyıcıyı da üretir. Program tuşun anlamını bilmek zorunda değildir, bu yüzden markası bilinmeyen kumandalar da kopyalanır. Kayıt Flash'ta kalır.¦A remote talks by switching light of 38 kHz on and off for certain times. The RMT unit of the ESP32 writes these times down in microseconds by itself and sends them again in the same way, including the carrier. The program does not need to know what the key means, so remotes of unknown brands can be copied too. The record stays in Flash.»
try: «Kumandayı alıcıya tutup bir tuşa bas, sonra karttaki BOOT düğmesiyle gönder. Telefon kamerası kızılötesi LED'in yanışını mor bir ışık olarak gösterir.¦Point the remote at the receiver and press a key, then send it with the BOOT button of the board. A phone camera shows the infrared LED as a violet light.»
---
#include <Preferences.h>

const int «ALICI¦RECEIVER» = 4, «VERICI¦SENDER» = 5;
const size_t N = 96;  // «Bir simge, bir yanma ve bir sönme süresidir.¦One symbol is one time on and one time off.»
rmt_data_t «kayit¦record»[N];
size_t «boy¦length» = 0;
Preferences «depo¦store»;

void setup() {
  Serial.begin(115200);
  pinMode(BOOT_PIN, INPUT_PULLUP);
  // «1 MHz: süreler doğrudan mikrosaniyedir.¦1 MHz: the times are plain microseconds.»
  bool «tamam¦ok» = rmtInit(«ALICI¦RECEIVER», RMT_RX_MODE, RMT_MEM_NUM_BLOCKS_2, 1000000) && rmtInit(«VERICI¦SENDER», RMT_TX_MODE, RMT_MEM_NUM_BLOCKS_2, 1000000);
  rmtSetRxMaxThreshold(«ALICI¦RECEIVER», 12000);          // «12 ms sessizlik: mesaj bitti.¦12 ms of silence: the message is over.»
  // «Taşıyıcının üçte biri açık: LED ısınmaz. Üçüncü değer false: taşıyıcı ışığın yandığı sürelere biner.¦The carrier is on for a third of the time, so the LED stays cool. The third value is false: the carrier goes into the times when the light is on.»
  rmtSetCarrier(«VERICI¦SENDER», true, false, 38000, 0.33);
  if (!«tamam¦ok») Serial.println("«RMT kurulamadi¦could not set up the RMT»");

  «depo¦store».begin("ir");
  «boy¦length» = «depo¦store».getBytes("k", «kayit¦record», sizeof(«kayit¦record»)) / sizeof(rmt_data_t);
  Serial.printf("«kayitta %u simge var¦%u symbols on record»\n", (unsigned)«boy¦length»);
}

void «dinle¦listen»() {
  // «static: süre dolsa da birim buraya yazmayı sürdürebilir; işlev bitince silinen bir yer olmamalı.¦static: the unit may still write here after the time is up, so this place must not vanish when the function ends.»
  static rmt_data_t «gelen¦received»[N];
  static size_t n;
  n = N;
  if (!rmtRead(«ALICI¦RECEIVER», «gelen¦received», &n, 200) || n < 10) return;  // «Kısa olanlar parazittir.¦Short ones are noise.»
  for (size_t i = 0; i < n; i++) {
    // «Alıcı modül ışık gelince çıkışını düşürür; göndermek için ters çevrilir.¦The receiver module pulls its output low when it sees light; for sending it is turned round.»
    «gelen¦received»[i].level0 = !«gelen¦received»[i].level0;
    «gelen¦received»[i].level1 = !«gelen¦received»[i].level1;
  }
  Serial.printf("«kaydedildi: %u simge. Ilk sureler (us)¦stored: %u symbols. First times (us)»:", (unsigned)n);
  for (size_t i = 0; i < 6; i++) Serial.printf(" %u %u", (unsigned)«gelen¦received»[i].duration0, (unsigned)«gelen¦received»[i].duration1);
  Serial.println(n == N ? "  «(yer yetmedi, kopya eksik)¦(no room left, the copy is incomplete)»" : "");
  memcpy(«kayit¦record», «gelen¦received», sizeof(«kayit¦record»));
  «boy¦length» = n;
  «depo¦store».putBytes("k", «kayit¦record», n * sizeof(rmt_data_t));
}

void loop() {
  if (digitalRead(BOOT_PIN) == LOW && «boy¦length» > 0) {
    bool «tamam¦ok» = rmtWrite(«VERICI¦SENDER», «kayit¦record», «boy¦length», 500);
    Serial.println(«tamam¦ok» ? "«gonderildi¦sent»" : "«gonderilemedi¦not sent»");
    while (digitalRead(BOOT_PIN) == LOW) delay(10);
    delay(300);  // «Kendi gönderdiğimizi yeniden kaydetmeyelim.¦Do not record what we have just sent.»
    return;
  }
  «dinle¦listen»();
}
