name: «ESP32_Frekans_Sayaci¦ESP32_Frequency_Counter»
title: «ESP32: Megahertze kadar frekans sayacı (darbe sayıcı)¦ESP32: Frequency counter into the megahertz (pulse counter)»
cat: families
boards: esp32
parts: «Bir kablo¦One wire»
wiring: «Pin 4 → pin 5 (deneme sinyali). Dış sinyal için kabloyu çıkar ve en çok 3,3 V'luk sinyali pin 5'e ver.¦Pin 4 → pin 5 (test signal). For a signal from outside remove the wire and give pin 5 a signal of 3.3 V at most.»
about: «Kesmeyle sayarken frekans yükseldikçe işlemci başka iş yapamaz olur, sonra da darbe kaçırır. ESP32 ve ESP32-S3'teki darbe sayıcı (PCNT) kenarları donanımda sayar; program yalnız ara sıra sayıya bakar. Sayaç 32767'de dolduğunda sürücü üst basamakları kendisi ekler. ESP32-C3'te bu birim yoktur.¦When you count with interrupts, a rising frequency leaves the processor no time for anything else, and in the end it misses pulses. The pulse counter (PCNT) of the ESP32 and ESP32-S3 counts the edges in hardware, and the program only looks at the number now and then. When the counter is full at 32767, the driver adds the higher digits by itself. The ESP32-C3 has no such unit.»
try: «Monitörden 1000, 1000000 ve 5000000 gönder: deneme sinyalinin frekansı değişir. Ölçüm süresini (KAPI) 100 ms'ye indir ve düşük frekansta basamakların azaldığını gör.¦Send 1000, 1000000 and 5000000 from the monitor to change the frequency of the test signal. Shorten the time of a measurement (GATE) to 100 ms and see digits get lost at low frequencies.»
---
#include "soc/soc_caps.h"
#if !SOC_PCNT_SUPPORTED
#error «Bu cipte darbe sayici (PCNT) yok. ESP32 ya da ESP32-S3 sec.¦This chip has no pulse counter (PCNT). Choose an ESP32 or ESP32-S3.»
#endif
#include "driver/pulse_cnt.h"

const int «DENEME¦TEST_PIN» = 4, «GIRIS¦INPUT_PIN» = 5, «DOLU¦FULL» = 32767;
const uint32_t «KAPI¦GATE» = 1000;  // ms
pcnt_unit_handle_t «sayici¦counter»;

bool «sayiciKur¦setupCounter»() {
  pcnt_unit_config_t «birim¦unit» = {};
  «birim¦unit».low_limit = -1;
  «birim¦unit».high_limit = «DOLU¦FULL»;
  «birim¦unit».flags.accum_count = true;  // «Dolunca sıfırlama, üstüne ekle.¦Do not start from zero when full, add up.»
  if (pcnt_new_unit(&«birim¦unit», &«sayici¦counter») != ESP_OK) return false;

  pcnt_chan_config_t «kanal¦channel» = {};
  «kanal¦channel».edge_gpio_num = «GIRIS¦INPUT_PIN»;
  «kanal¦channel».level_gpio_num = -1;
  pcnt_channel_handle_t k;
  if (pcnt_new_channel(«sayici¦counter», &«kanal¦channel», &k) != ESP_OK) return false;
  // «Yükselen kenarda bir artır, düşende bir şey yapma.¦Add one at a rising edge, do nothing at a falling one.»
  pcnt_channel_set_edge_action(k, PCNT_CHANNEL_EDGE_ACTION_INCREASE, PCNT_CHANNEL_EDGE_ACTION_HOLD);
  return pcnt_unit_add_watch_point(«sayici¦counter», «DOLU¦FULL») == ESP_OK  // «Taşma anını haber verir; üst basamaklar buna dayanır.¦Reports the overflow, which the higher digits depend on.»
         && pcnt_unit_enable(«sayici¦counter») == ESP_OK && pcnt_unit_clear_count(«sayici¦counter») == ESP_OK && pcnt_unit_start(«sayici¦counter») == ESP_OK;
}

void «denemeSinyali¦testSignal»(uint32_t hz) {
  ledcDetach(«DENEME¦TEST_PIN»);
  // «Birimin saati çipe göre 40 ya da 80 MHz'dir. Bu frekansta en çok kaç bitlik çözünürlük çıkar?¦The unit has a clock of 40 or 80 MHz, depending on the chip. How many bits of resolution does it allow at this frequency?»
  uint8_t bit = 1;
  while (bit < 10 && (40000000UL >> (bit + 1)) >= hz) bit++;
  if (ledcAttach(«DENEME¦TEST_PIN», hz, bit)) ledcWrite(«DENEME¦TEST_PIN», 1 << (bit - 1));  // «Yarısı açık¦Half on»
  Serial.printf("«deneme sinyali¦test signal» %lu Hz\n", (unsigned long)ledcReadFreq(«DENEME¦TEST_PIN»));
}

void setup() {
  Serial.begin(115200);
  if (!«sayiciKur¦setupCounter»()) Serial.println("«sayici kurulamadi¦could not set up the counter»");
  «denemeSinyali¦testSignal»(100000);
}

void loop() {
  static int «onceki¦last» = 0;
  static int64_t «an¦since» = esp_timer_get_time();
  if (Serial.available()) {
    long hz = Serial.parseInt();
    while (Serial.available()) Serial.read();
    if (hz >= 100 && hz <= 10000000) «denemeSinyali¦testSignal»(hz);
  }
  delay(«KAPI¦GATE»);
  int n = 0;
  pcnt_unit_get_count(«sayici¦counter», &n);
  int64_t t = esp_timer_get_time();
  uint32_t «fark¦change» = (uint32_t)n - (uint32_t)«onceki¦last»;  // «Sayı 32 biti aşsa da doğru¦Right even beyond 32 bits»
  double hz = «fark¦change» * 1e6 / (t - «an¦since»);           // «delay() tam değildir; gerçek süreye bölünür.¦delay() is not exact, so divide by the real time.»
  «onceki¦last» = n;
  «an¦since» = t;
  if (hz >= 1e6) Serial.printf("%.5f MHz\n", hz / 1e6);
  else if (hz >= 1e3) Serial.printf("%.3f kHz\n", hz / 1e3);
  else Serial.printf("%.0f Hz\n", hz);
}
