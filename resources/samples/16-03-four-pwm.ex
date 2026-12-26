name: «Dort_PWM_Frekansi¦Four_PWM_Speeds»
title: «Aynı anda dört ayrı PWM frekansı¦Four PWM frequencies at once»
cat: pico
boards: pico
about: «analogWrite() bütün pinlerde aynı frekansı kullanır; oysa servo 50 Hz, bilgisayar fanı 25 kHz ister. RP2040'ta sekiz bağımsız PWM birimi vardır ve her biri iki komşu pini sürer: 2 ile 3, 4 ile 5 gibi. Frekans yükseldikçe doluluk için kalan adım azalır.¦analogWrite() uses one frequency for all pins, yet a servo wants 50 Hz and a computer fan 25 kHz. The RP2040 has eight independent PWM units, each driving two neighbouring pins such as 2 and 3 or 4 and 5. The higher the frequency, the fewer steps are left for the duty.»
try: «Pin 5'e 100 Hz iste: aynı birimi paylaştığı için pin 4'ün frekansı da değişir.¦Ask for 100 Hz on pin 5: it shares a unit with pin 4, whose frequency changes too.»
---
#include <hardware/clocks.h>
#include <hardware/pwm.h>

// «Ulaşılan gerçek frekansı döndürür. En düşük değer 200 MHz saatte yaklaşık 12 Hz'dir.¦Returns the frequency really reached. With a 200 MHz clock the lowest is about 12 Hz.»
float «pwmKur¦startPwm»(uint pin, uint32_t hz, float «doluluk¦duty», uint32_t &«adim¦steps») {
  uint «birim¦slice» = pwm_gpio_to_slice_num(pin);
  uint32_t «saat¦clock» = clock_get_hz(clk_sys);
  // «Sayaç 16 bittir. Bölen on altıda birlik adımlarla ayarlanır; sayacın sığdığı en küçüğü seçilir, çünkü en çok adımı o verir.¦The counter has 16 bits. The divider moves in sixteenths; take the smallest one that lets the counter fit, because it leaves the most steps.»
  uint32_t «bolen16¦divider16» = «saat¦clock» / (4096ULL * hz) + 1;
  «bolen16¦divider16» = constrain(«bolen16¦divider16», 16UL, 4095UL);
  «adim¦steps» = min((uint32_t)(«saat¦clock» * 16ULL / «bolen16¦divider16» / hz), (uint32_t)65536);

  pwm_set_clkdiv_int_frac4(«birim¦slice», «bolen16¦divider16» / 16, «bolen16¦divider16» % 16);
  pwm_set_wrap(«birim¦slice», «adim¦steps» - 1);
  pwm_set_gpio_level(pin, «adim¦steps» * «doluluk¦duty»);
  gpio_set_function(pin, GPIO_FUNC_PWM);
  pwm_set_enabled(«birim¦slice», true);
  return «saat¦clock» * 16.0f / «bolen16¦divider16» / «adim¦steps»;
}

struct «Kanal¦Channel» {
  uint pin;
  uint32_t hz;
  float «doluluk¦duty»;
  const char *«is¦purpose»;
  float «gercek¦real»;     // «Bu ikisini pwmKur() doldurur.¦startPwm() fills in these two.»
  uint32_t «adim¦steps»;
} «kanallar¦channels»[] = {
  {2, 50, 0.075, "«servo, orta konum¦servo, centre»", 0, 0},  // «20 ms'nin %7,5'i = 1,5 ms¦7.5 % of 20 ms = 1.5 ms»
  {4, 440, 0.5, "«ses (la)¦tone (A)»", 0, 0},
  {6, 1000, 0.25, "«LED, %25¦LED, 25 %»", 0, 0},
  {8, 25000, 0.6, "«fan, %60¦fan, 60 %»", 0, 0},
};

void setup() {
  Serial.begin(115200);
  for («Kanal¦Channel» &k : «kanallar¦channels») k.«gercek¦real» = «pwmKur¦startPwm»(k.pin, k.hz, k.«doluluk¦duty», k.«adim¦steps»);
}

void loop() {
  // «Sinyali donanım üretir; program yalnız yazdırır.¦The hardware makes the signals; the program only prints.»
  for (const «Kanal¦Channel» &k : «kanallar¦channels») Serial.printf("GP%u  %9.3f Hz  %5lu «adim¦steps»  %s\n", k.pin, k.«gercek¦real», (unsigned long)k.«adim¦steps», k.«is¦purpose»);
  Serial.println();
  delay(3000);
}
