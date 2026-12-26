name: «STM32_Acilis_Raporu¦STM32_Restart_Report»
title: «STM32: Neden yeniden başladım? (bekçi köpeği ve çip kimliği)¦STM32: Why did I restart? (watchdog and chip identity)»
cat: families
boards: stm32
about: «Uzakta çalışan bir kart takılırsa düğmesine basacak kimse yoktur. Bağımsız bekçi köpeğinin (IWDG) kendi saati vardır: ana saat dursa bile işler ve bir kez başlayınca durdurulamaz. Program açılışta neden başladığını yazar, takılmaları pil bölümündeki yazmaçta sayar ve çipin eşsiz 96 bitlik numarasından kendine bir ad verir.¦Nobody is there to press the button when a board in a remote place hangs. The independent watchdog (IWDG) has a clock of its own: it works even if the main clock fails, and once started it cannot be stopped. At the start the program tells why it started, counts the hang-ups in a backup register and makes itself a name from the unique 96-bit number of the chip.»
try: «Monitörden t gönder: program bilerek takılır, dört saniye sonra kart kendini başlatır ve sayı artar. r ile yazılımdan başlat, RESET düğmesine de bas; üç nedeni karşılaştır.¦Send h from the monitor: the program hangs on purpose, the board restarts by itself after four seconds and the count goes up. Restart it from software with r and also press RESET; compare the three reasons.»
---
#include <IWatchdog.h>
#include "backup.h"

#if !defined(RCC_FLAG_IWDGRST) && defined(RCC_FLAG_IWDG1RST)
#define RCC_FLAG_IWDGRST RCC_FLAG_IWDG1RST  // «STM32H7'deki adı¦Its name on the STM32H7»
#endif

const uint32_t «SAYAC_YERI¦COUNTER_AT» = LL_RTC_BKP_DR2;  // «RESET'ten etkilenmez; besleme ve VBAT birlikte kesilirse silinir.¦Survives a RESET; is lost only if the supply and VBAT both go away.»

const char *«nedenBul¦findReason»() {
  // «NRST pini her başlatmada bayrak kaldırır; bu yüzden en sona bakılır.¦The NRST pin sets its flag at every restart, so it is checked last.»
  const char *«neden¦reason» = "«bilinmiyor¦unknown»";
  if (__HAL_RCC_GET_FLAG(RCC_FLAG_IWDGRST)) «neden¦reason» = "«bekci kopegi: program takilmisti¦watchdog: the program hung»";
  else if (__HAL_RCC_GET_FLAG(RCC_FLAG_SFTRST)) «neden¦reason» = "«yazilim istedi¦asked by software»";
#ifdef RCC_FLAG_PORRST
  else if (__HAL_RCC_GET_FLAG(RCC_FLAG_PORRST)) «neden¦reason» = "«elektrik geldi¦power came on»";
#endif
#ifdef RCC_FLAG_PWRRST  // «STM32G0, C0 ve U0'daki adı¦Its name on the STM32G0, C0 and U0»
  else if (__HAL_RCC_GET_FLAG(RCC_FLAG_PWRRST)) «neden¦reason» = "«elektrik geldi ya da cok dustu¦power came on or dropped too low»";
#endif
#ifdef RCC_FLAG_BORRST
  else if (__HAL_RCC_GET_FLAG(RCC_FLAG_BORRST)) «neden¦reason» = "«elektrik geldi ya da cok dustu¦power came on or dropped too low»";
#endif
  else if (__HAL_RCC_GET_FLAG(RCC_FLAG_PINRST)) «neden¦reason» = "«RESET dugmesi¦RESET button»";
  __HAL_RCC_CLEAR_RESET_FLAGS();  // «Silinmezse bir sonraki açılış eski nedenleri de görür.¦Otherwise the next start would still see the old reasons.»
  return «neden¦reason»;
}

void setup() {
  Serial.begin(115200);
  delay(500);
  bool «takildi¦hung» = __HAL_RCC_GET_FLAG(RCC_FLAG_IWDGRST);
  enableBackupDomain();
  uint32_t «sayi¦count» = getBackupRegister(«SAYAC_YERI¦COUNTER_AT») + («takildi¦hung» ? 1 : 0);
  setBackupRegister(«SAYAC_YERI¦COUNTER_AT», «sayi¦count»);

  // «Aynı silikon plakadan kesilen çiplerin numaraları çok benzer; üç parça karıştırılır.¦Chips from the same wafer have very similar numbers, so the three parts are mixed.»
  uint32_t k = HAL_GetUIDw0() * 2654435761UL ^ HAL_GetUIDw1() * 40503UL ^ HAL_GetUIDw2();
  Serial.printf("\n«ben¦I am» «kart¦board»-%04X, «neden¦reason»: %s\n", (unsigned)((k ^ k >> 16) & 0xFFFF), «nedenBul¦findReason»());
  Serial.printf("«takilma sayisi¦hang-ups» %lu\n", (unsigned long)«sayi¦count»);
  IWatchdog.begin(4000000);  // «µs. Saati kabadır; süre çipten çipe epeyce değişir.¦µs. Its clock is rough; the time differs quite a bit from chip to chip.»
}

void loop() {
  IWatchdog.reload();  // «Yalnız burada: loop() dönmüyorsa kart gerçekten takılmıştır.¦Only here: if loop() does not come round, the board really hangs.»
  switch (Serial.read()) {
    case '«t¦h»':
      Serial.println("«takiliyorum...¦hanging...»");
      while (true) {}
    case 'r':
      Serial.flush();
      NVIC_SystemReset();
  }
}
