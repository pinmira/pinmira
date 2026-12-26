name: «STM32_Besleme_Olcer¦STM32_Supply_Meter»
title: «STM32: Kendi beslemesini ve sıcaklığını ölçen çip¦STM32: A chip that measures its own supply and temperature»
cat: families
boards: stm32
about: «analogRead() bir gerilimi hep beslemeyle karşılaştırır; pil zayıflayınca ölçüm de kayar. STM32'nin içinde beslemeden bağımsız sabit bir gerilim (VREFINT) ve bir sıcaklık algılayıcısı vardır. Yeni ailelerde bunların fabrikada ölçülmüş değerleri de çipte yazılıdır. Program beslemeyi bulur ve PA0'ı doğru gerilim olarak yazar.¦analogRead() always compares a voltage with the supply, so readings drift when the battery gets weak. Inside every STM32 there is a fixed voltage that does not depend on the supply (VREFINT) and a temperature sensor. In newer families the chip also holds the values measured at the factory. The program finds the supply and prints PA0 as a true voltage.»
try: «Kartı bir kez USB'den, bir kez de 3,3 V pininden iki kalem pille besle: besleme değişir, PA0'a bağladığın pilin gerilimi aynı kalır. PA0'a 3,3 V'tan fazlasını bağlama. Aynı anda iki kaynaktan besleme: pille çalışırken çıktıyı bir USB-seri çeviriciyle oku ve çeviricinin + ucunu boşta bırak.¦Power the board from USB once, and once from two AA cells on the 3.3 V pin: the supply changes, but the voltage of a battery on PA0 stays the same. Never put more than 3.3 V on PA0, and never use both supplies at the same time: on batteries read the output with a USB serial adapter and leave its + open.»
---
#include "stm32yyxx_ll_adc.h"

const int «ZAYIF¦LOW_MV» = 2700, «TAMAM¦GOOD_MV» = 2850;  // «mV; iki sınır uyarının titremesini önler.¦mV; two limits keep the warning from flickering.»

uint32_t «oku¦readMean»(int pin) {
  uint32_t t = 0;
  for (int i = 0; i < 16; i++) t += analogRead(pin);
  return (t + 8) / 16;
}

uint32_t «besleme¦supply»() {
  uint32_t «ham¦raw» = max(«oku¦readMean»(AVREF), (uint32_t)1);
#ifdef VREFINT_CAL_ADDR
  // «Fabrika, 3,3 V ya da 3,0 V'ta okuduğu değeri çipe yazmıştır.¦The factory stored what it read at 3.3 V or 3.0 V in the chip.»
  return __LL_ADC_CALC_VREFANALOG_VOLTAGE(«ham¦raw», LL_ADC_RESOLUTION_12B);
#else
  return 1200UL * 4095 / «ham¦raw»;  // «STM32F1: fabrika değeri yok. Tipik 1,20 V, çipten çipe 1,16 ile 1,26 V arası¦STM32F1: no factory value. Typically 1.20 V, between 1.16 and 1.26 V from chip to chip»
#endif
}

float «sicaklik¦temperature»(uint32_t mV) {
  uint32_t «ham¦raw» = «oku¦readMean»(ATEMP);
#ifdef __LL_ADC_CALC_TEMPERATURE
  return __LL_ADC_CALC_TEMPERATURE(mV, «ham¦raw», LL_ADC_RESOLUTION_12B);
#elif defined(STM32F1xx)
  return 25 + (1430.0f - «ham¦raw» * (float)mV / 4095) / 4.3f;  // «STM32F103'ün tipik değerleri; birkaç derece şaşabilir.¦Typical values of the STM32F103; can be some degrees off.»
#else
  return 30 + («ham¦raw» * (float)mV / 4095 - 760) / 2.5f;  // «STM32C0 ve F2: tipik 760 mV, derece başına 2,5 mV artar.¦STM32C0 and F2: typically 760 mV, rising by 2.5 mV per degree.»
#endif
}

void setup() {
  Serial.begin(115200);
  analogReadResolution(12);
}

void loop() {
  static bool «uyari¦warning» = false;
  uint32_t mV = «besleme¦supply»();
  if (mV < «ZAYIF¦LOW_MV») «uyari¦warning» = true;
  if (mV > «TAMAM¦GOOD_MV») «uyari¦warning» = false;

  Serial.print("«besleme¦supply» ");
  Serial.print(mV);
  Serial.print(" mV, PA0 ");
  Serial.print(«oku¦readMean»(PA0) * mV / 4095);
  Serial.print(" mV, «cip¦chip» ");
  Serial.print(«sicaklik¦temperature»(mV), 1);
  Serial.println(«uyari¦warning» ? " C  «PIL ZAYIF¦BATTERY LOW»" : " C");
  delay(1000);
}
