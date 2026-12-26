name: «ESP32_Dokunmayla_Uyanan_Lamba¦ESP32_Touch_Wake_Lamp»
title: «ESP32: Uykudan dokunmayla uyanan lamba¦ESP32: Lamp that wakes from sleep at a touch»
cat: families
boards: esp32
parts: «Kısa kablo ya da metal parça, LED, 220 Ω direnç¦Short wire or piece of metal, LED, 220 Ω resistor»
wiring: «Pin 4 → kablo (öbür ucu boşta ya da metale bağlı); pin 5 → 220 Ω → LED → GND¦Pin 4 → wire (other end open or on the metal); pin 5 → 220 Ω → LED → GND»
about: «Derin uykuda işlemci kapalıdır, ama ESP32 ve ESP32-S3'ün dokunma birimi küçük bir saatle bakmayı sürdürür. Program uyumadan önce boştaki değeri ölçüp eşiği ona göre kurar; dokunma çipi uyandırır ve program setup() ile yeniden başlar. Sayaç, uykuda da yaşayan RTC belleğindedir. ESP32-C3'te dokunma birimi yoktur.¦In deep sleep the processor is off, but the touch unit of the ESP32 and ESP32-S3 keeps looking with a small clock. Before falling asleep the program measures the idle value and sets the limit from it; a touch wakes the chip and the program starts again at setup(). The counter lives in the RTC memory, which survives the sleep. The ESP32-C3 has no touch unit.»
try: «Kabloyu metal bir kâseye ya da saksıya bağla: bütün kâse düğme olur. Kendiliğinden yanıyorsa ESIK değerini büyüt, dokunmayı duymuyorsa küçült.¦Connect the wire to a metal bowl or a flower pot: the whole bowl becomes a button. Raise LIMIT if the lamp comes on by itself, lower it if it misses a touch.»
---
#include "esp_sleep.h"
#include "soc/soc_caps.h"
#if !SOC_TOUCH_SENSOR_SUPPORTED
#error «Bu cipte dokunma birimi yok. ESP32 ya da ESP32-S3 sec.¦This chip has no touch unit. Choose an ESP32 or ESP32-S3.»
#endif

const int «DOKUN¦TOUCH» = 4, «LAMBA¦LAMP» = 5;
const float «ESIK¦LIMIT» = 20;                 // «Boştaki değerden yüzde kaç sapınca dokunma sayılsın?¦A change of how many percent counts as a touch?»
const uint32_t «YANMA¦LIT_FOR» = 15000;        // ms
const uint64_t «TAZELE¦REFRESH» = 10 * 60;     // «saniye¦seconds»
RTC_DATA_ATTR uint32_t «sayi¦count» = 0;      // «Uykuda silinmez, elektrik kesilince silinir.¦Survives sleep, but not a power cut.»

touch_value_t «ortalama¦average»(int n) {
  uint64_t t = 0;
  for (int i = 0; i < n; i++) t += touchRead(«DOKUN¦TOUCH»);
  return t / n;
}

void «isikDegistir¦fadeTo»(int «hedef¦target») {
  static int «simdi¦now» = 0;
  while («simdi¦now» != «hedef¦target») {
    «simdi¦now» += «simdi¦now» < «hedef¦target» ? 1 : -1;
    analogWrite(«LAMBA¦LAMP», «simdi¦now»);
    delay(3);
  }
}

void setup() {
  Serial.begin(115200);
  touchSetDefaultThreshold(«ESIK¦LIMIT»);  // «ESP32 eşiği buradan alır; ilk okumadan önce yazılmalı.¦The ESP32 takes its limit from here; must come before the first reading.»
  pinMode(«LAMBA¦LAMP», OUTPUT);

  if (esp_sleep_get_wakeup_causes() & 1UL << ESP_SLEEP_WAKEUP_TOUCHPAD) {  // «Her uyanma nedeninin bir biti vardır.¦Each reason for waking up has a bit.»
    Serial.printf("«dokunma¦touch» %lu\n", (unsigned long)++«sayi¦count»);
    «isikDegistir¦fadeTo»(255);
    delay(«YANMA¦LIT_FOR»);
    «isikDegistir¦fadeTo»(0);
  } else {
    Serial.println("«kabloya dokunma, olculuyor¦do not touch the wire, measuring»");
    delay(1000);
  }

  // «El hâlâ üstündeyse boştaki değer yanlış çıkar: iki ölçüm birbirine yakın olana kadar bekle.¦With a hand still on it the idle value would be wrong: wait until two readings are close.»
  touch_value_t «bosta¦idle» = «ortalama¦average»(50);
  for (int i = 0; i < 20; i++) {
    delay(300);
    touch_value_t «yeni¦again» = «ortalama¦average»(50);
    bool «yakin¦close» = fabsf((float)«yeni¦again» - (float)«bosta¦idle») < 0.03f * «bosta¦idle»;
    «bosta¦idle» = «yeni¦again»;
    if («yakin¦close») break;
  }
  Serial.printf("«bosta¦idle» %lu, «uyuyorum¦going to sleep»\n", (unsigned long)«bosta¦idle»);
  Serial.flush();
  touchSleepWakeUpEnable(«DOKUN¦TOUCH», «bosta¦idle» * «ESIK¦LIMIT» / 100);  // «S3 eşiği buradan alır: boştakine eklenen fark.¦The S3 takes its limit from here: the difference added to the idle value.»
  // «Nem ve sıcaklık boştaki değeri kaydırır, ölçerken el de üstünde kalmış olabilir: arada bir uyanıp yeniden ölç.¦Moisture and temperature shift the idle value, and a hand may have been on it while measuring: wake now and then and measure again.»
  esp_sleep_enable_timer_wakeup(«TAZELE¦REFRESH» * 1000000);
  esp_deep_sleep_start();
}

void loop() {}  // «Buraya hiç gelinmez.¦Never reached.»
