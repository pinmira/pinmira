name: «STM32_Kablo_Metresi¦STM32_Length_Meter»
title: «STM32: Kablo metresi (enkoderi zamanlayıcı sayar)¦STM32: Cable length meter (the timer counts the encoder)»
cat: families
boards: stm32
parts: «Enkoder (sanayi tipi 600 darbe ya da döner düğme modülü), 10 cm çevreli tekerlek, 2 adet 10 kΩ direnç¦Encoder (industrial type with 600 pulses, or a knob module), wheel with 10 cm circumference, 2 resistors of 10 kΩ»
wiring: «A → PA0, B → PA1, ikisi de 10 kΩ → 3.3V; enkoderin GND'si karta. Sanayi tipinin + ucu kendi beslemesine gider (etiketinde yazar, çoğunda 5-24 V), o beslemenin GND'si de karta. Yalnız açık kollektörlü (NPN) ya da 3,3 V çıkışlı enkoder kullan. Döner düğme modülünde + → 3.3V, dirençler içindedir.¦A → PA0, B → PA1, each also 10 kΩ → 3.3V; GND of the encoder to the board. The + of an industrial type goes to a supply of its own (see the label, often 5-24 V), whose GND also joins the board. Use only an encoder with open collector (NPN) or 3.3 V outputs. On a knob module + → 3.3V, and the resistors are built in.»
about: «STM32 zamanlayıcısı enkoderin iki hattına doğrudan bağlanır, yönü kendisi anlar ve dört kenarın hepsini sayar. Kesme yoktur: tekerlek saniyede on binlerce adım dönse de program hiç yorulmaz ve adım kaçmaz.¦A timer of the STM32 connects straight to the two lines of the encoder, works out the direction by itself and counts all four edges. There are no interrupts: even at tens of thousands of steps per second the program has no work and misses nothing.»
try: «DARBE ve CEVRE_MM değerlerini kendi enkoderine göre yaz. Tekerleği hızla çevir: loop() her turda yarım saniye uyuduğu hâlde uzunluk doğrudur. Sıfırlamak için monitörden 0 gönder.¦Set PULSES and AROUND_MM for your own encoder. Spin the wheel fast: the length is right although loop() sleeps half a second every round. Send 0 from the monitor to start from zero.»
---
#include "stm32yyxx_ll_tim.h"

#if !defined(TIM2) || defined(STM32WBAxx) || defined(STM32WB0x) || defined(STM32WL3x)
#error «Bu cipte bu ornegin zamanlayicilari ya da pinleri yok; baska bir STM32 sec.¦This chip lacks the timers or pins of this example; choose another STM32.»
#endif

const int «DARBE¦PULSES» = 600;          // «Enkoderin bir turda verdiği darbe; döner düğmede genellikle 20¦Pulses per turn of the encoder; usually 20 for a knob»
const float «CEVRE_MM¦AROUND_MM» = 100;  // «Tekerleğin çevresi¦Circumference of the wheel»
HardwareTimer «sayac¦counter»;
int32_t «toplam¦total» = 0;

void setup() {
  Serial.begin(115200);
  «sayac¦counter».setup(TIM2);
  «sayac¦counter».setMode(1, TIMER_INPUT_CAPTURE_RISING, PA0, FILTER_DTS32_N8);
  «sayac¦counter».setMode(2, TIMER_INPUT_CAPTURE_RISING, PA1, FILTER_DTS32_N8);
  «sayac¦counter».setOverflow(0x10000);
  // «Sayacı artık saat değil, iki girişin kenarları yürütür.¦From now on the edges of both inputs move the counter, not the clock.»
  LL_TIM_SetEncoderMode(TIM2, LL_TIM_ENCODERMODE_X4_TI12);
  «sayac¦counter».resume();
}

void loop() {
  static uint16_t «onceki¦last» = 0;
  static uint32_t «an¦since» = millis();
  if (Serial.read() == '0') «toplam¦total» = 0;

  // «16 bitlik fark işaretli okunur: sayaç başa dönse de, geri gitse de doğrudur.¦The 16-bit difference is read as signed: right when the counter wraps and when it runs backwards.»
  uint16_t «simdi¦now» = «sayac¦counter».getCount();
  int16_t «fark¦change» = «simdi¦now» - «onceki¦last»;
  «onceki¦last» = «simdi¦now»;
  «toplam¦total» += «fark¦change»;

  float mm = «CEVRE_MM¦AROUND_MM» / (4.0f * «DARBE¦PULSES»);  // «Bir adım kaç mm?¦How many mm is one step?»
  uint32_t t = millis(), «gecen¦passed» = max(t - «an¦since», (uint32_t)1);
  float «hiz¦speed» = «fark¦change» * mm / «gecen¦passed»;  // «mm/ms, yani m/s¦mm/ms, which is m/s»
  «an¦since» = t;
  Serial.print("«uzunluk¦length» ");
  Serial.print(«toplam¦total» * mm / 1000, 3);
  Serial.print(" m, «hiz¦speed» ");
  Serial.print(«hiz¦speed», 2);
  Serial.println(" m/s");
  delay(500);
}
