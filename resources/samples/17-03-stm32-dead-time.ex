name: «STM32_Olu_Zaman¦STM32_Dead_Time»
title: «STM32: Asla birlikte açılmayan iki çıkış (ölü zaman)¦STM32: Two outputs that are never on together (dead time)»
cat: families
boards: stm32
about: «Motor sürücüde ve güç kaynağında iki transistör sırayla açılır; bir an bile birlikte açılırlarsa beslemeyi kısa devre ederler. STM32'nin TIM1 zamanlayıcısı ters eş çıkış üretir ve her geçişe ayarlanabilir bir boşluk koyar. Program iki pini aynı anda okuyup bunu kendisi doğrular; ölçü aleti ve parça gerekmez.¦In motor drivers and power supplies two transistors take turns; if both are on even for a moment, they short the supply. Timer TIM1 of the STM32 makes an opposite twin output and puts an adjustable gap at every change. The program reads both pins at the same instant and checks this itself, so no instrument or parts are needed.»
try: «Monitörden 0, 500, 2000 ve 10000 gönder (nanosaniye) ve “ikisi kapalı” payının büyüdüğünü gör. “ikisi açık” 0'dan büyük her değerde sıfır kalmalıdır. Gerçek bir köprüyü ancak bundan sonra, transistörlerinin veri sayfasına uyan bir süreyle bağla.¦Send 0, 500, 2000 and 10000 (nanoseconds) from the monitor and see the share of “both off” grow. “both on” must stay at zero for every value above 0. Connect a real bridge only after that, with a time that fits the data sheet of its transistors.»
---
#include "stm32yyxx_ll_tim.h"

#if !defined(TIM1) || defined(STM32WBAxx) || defined(STM32WB0x)
#error «Bu cipte bu ornegin zamanlayicilari ya da pinleri yok; baska bir STM32 sec.¦This chip lacks the timers or pins of this example; choose another STM32.»
#endif

// «İki pin de A kapısında olduğu için tek okumada birlikte görülür.¦Both pins are on port A, so a single read sees them together.»
const uint32_t «UST¦UPPER» = 1 << 8, «ALT¦LOWER» = 1 << 7;
HardwareTimer pwm;

void «oluZaman¦setDeadTime»(uint32_t ns) {
  ns = min(ns, 1000000UL / (pwm.getTimerClkFreq() / 1000000) * 1008 / 1000);  // «Yazmaca en çok 1008 saat vuruşu sığar.¦The register holds at most 1008 clock ticks.»
  // «Makro, nanosaniyeyi yazmacın dört kademeli koduna çevirir.¦The macro turns nanoseconds into the code of the register, which has four ranges.»
  uint32_t «kod¦code» = __LL_TIM_CALC_DEADTIME(pwm.getTimerClkFreq(), LL_TIM_GetClockDivision(TIM1), ns);
  LL_TIM_OC_SetDeadTime(TIM1, «kod¦code»);
  Serial.printf("«olu zaman¦dead time» %lu ns, «yazmac kodu¦register code» %lu\n", (unsigned long)ns, (unsigned long)«kod¦code»);
}

void «denetle¦check»() {
  const int N = 50000;
  int «ikisi¦both» = 0, «hic¦none» = 0, «ustAcik¦upperOn» = 0;
  for (int i = 0; i < N; i++) {
    uint32_t p = GPIOA->IDR & («UST¦UPPER» | «ALT¦LOWER»);
    if (p == («UST¦UPPER» | «ALT¦LOWER»)) «ikisi¦both»++;
    else if (p == 0) «hic¦none»++;
    else if (p == «UST¦UPPER») «ustAcik¦upperOn»++;
  }
  Serial.print("«ust acik¦upper on» (%): ");
  Serial.print(100.0 * «ustAcik¦upperOn» / N, 1);
  Serial.print("  «ikisi kapali¦both off» (%): ");
  Serial.print(100.0 * «hic¦none» / N, 1);
  Serial.print("  «ikisi acik¦both on»: ");
  Serial.println(«ikisi¦both»);
}

void setup() {
  Serial.begin(115200);
  pwm.setup(TIM1);
  pwm.setMode(1, TIMER_OUTPUT_COMPARE_PWM1, PA8);  // «1. kanal¦Channel 1»
  pwm.setMode(1, TIMER_OUTPUT_COMPARE_PWM1, PA7);  // «1. kanalın ters eşi (CH1N)¦The opposite twin of channel 1 (CH1N)»
  pwm.setOverflow(20000, HERTZ_FORMAT);
  pwm.setCaptureCompare(1, 40, PERCENT_COMPARE_FORMAT);
  «oluZaman¦setDeadTime»(1000);
  pwm.resume();
}

void loop() {
  if (Serial.available()) {
    long ns = Serial.parseInt();
    while (Serial.available()) Serial.read();
    «oluZaman¦setDeadTime»(constrain(ns, 0, 10000));
  }
  «denetle¦check»();
  delay(1000);
}
