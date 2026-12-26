name: «STM32_Flash_Ayarlari¦STM32_Flash_Settings»
title: «STM32: Ayarları Flash'a tek silmeyle yaz¦STM32: Write settings to Flash with a single erase»
cat: families
boards: stm32
about: «Çoğu STM32'de EEPROM yoktur; EEPROM kütüphanesi onu Flash'ın son sayfasında taklit eder. Flash yalnız sayfa sayfa silinir ve F103'te bir sayfa en az 10.000 silmeye dayanır. EEPROM.put() değişen her bayt için sayfayı yeniden siler! Tamponlu işlevler bütün değişiklikleri RAM'de toplar ve bir kez siler.¦Most STM32 chips have no EEPROM; the EEPROM library imitates it in the last page of the Flash. Flash can only be erased page by page, and on an F103 a page lasts at least 10,000 erases. EEPROM.put() erases the page again for every byte that has changed! The buffered functions collect all changes in RAM and erase once.»
try: «Monitörden “ses 7”, “isik 80” gibi birkaç ayar gönder: hepsi son değişiklikten 3 saniye sonra birlikte yazılır. Yazma süresine bak; yeni bir ayardan hemen sonra “tek” gönderirsen değişen baytları tek tek yazar ve farkı gösterir. Sayfaları büyük olan F4 ailesinde bu çok uzun sürer.¦Send some settings such as “volume 7” and “light 80” from the monitor: they are written together 3 seconds after the last change. Look at the time it takes; send “single” right after a new setting to write the changed bytes one by one and see the difference. On the F4 family with its large pages this takes very long.»
---
#include <EEPROM.h>

struct «Ayarlar¦Settings» {
  uint32_t «imza¦mark»;
  int32_t «ses¦volume», «isik¦light»;
  uint32_t «yazma¦writes», «denetim¦check»;
};
const uint32_t «IMZA¦MARK» = 0x53544D32;
«Ayarlar¦Settings» «ayar¦settings» = {«IMZA¦MARK», 5, 50, 0, 0};
uint32_t «degisti¦changedAt» = 0;  // «0: yazılacak bir şey yok¦0: nothing to write»

uint32_t «topla¦sum»(const «Ayarlar¦Settings» &a) {
  return (a.«imza¦mark» * 31 + a.«ses¦volume») * 31 * 31 + a.«isik¦light» * 31 + a.«yazma¦writes»;
}

void «yukle¦load»() {
  «Ayarlar¦Settings» a;
  EEPROM.get(0, a);
  if (a.«imza¦mark» == «IMZA¦MARK» && a.«denetim¦check» == «topla¦sum»(a)) «ayar¦settings» = a;
  else Serial.println("«kayit yok, varsayilanlar¦no record, using defaults»");
}

void «kaydet¦save»(bool «tekTek¦singly») {
  «ayar¦settings».«yazma¦writes»++;
  «ayar¦settings».«denetim¦check» = «topla¦sum»(«ayar¦settings»);
  uint32_t t = millis();
#ifdef DATA_EEPROM_BASE
  (void)«tekTek¦singly»;
  EEPROM.put(0, «ayar¦settings»);  // «L0 ve L1 ailelerinde gerçek EEPROM vardır.¦The L0 and L1 families have a real EEPROM.»
#else
  if («tekTek¦singly») {
    EEPROM.put(0, «ayar¦settings»);
  } else {
    const uint8_t *p = (const uint8_t *)&«ayar¦settings»;
    eeprom_buffer_fill();  // «Sayfayı RAM'e al¦Copy the page to RAM»
    for (size_t i = 0; i < sizeof(«ayar¦settings»); i++) eeprom_buffered_write_byte(i, p[i]);
    eeprom_buffer_flush();  // «Bir kez sil, hepsini yaz¦Erase once, write all»
  }
#endif
  Serial.printf("%s, %lu ms, «toplam yazma¦writes so far» %lu\n", «tekTek¦singly» ? "«bayt bayt¦byte by byte»" : "«tek seferde¦in one go»", (unsigned long)(millis() - t), (unsigned long)«ayar¦settings».«yazma¦writes»);
}

void setup() {
  Serial.begin(115200);
  «yukle¦load»();
  Serial.printf("«ses¦volume» %ld, «isik¦light» %ld\n", (long)«ayar¦settings».«ses¦volume», (long)«ayar¦settings».«isik¦light»);
}

void loop() {
  if (Serial.available()) {
    String s = Serial.readStringUntil('\n');
    s.trim();
    long v = s.substring(s.indexOf(' ') + 1).toInt();
    if (s.startsWith("«ses¦volume» ")) «ayar¦settings».«ses¦volume» = constrain(v, 0, 10);
    else if (s.startsWith("«isik¦light» ")) «ayar¦settings».«isik¦light» = constrain(v, 0, 100);
    else if (s == "«tek¦single»") return «kaydet¦save»(true);
    else return;
    «degisti¦changedAt» = max(millis(), (uint32_t)1);
    Serial.printf("«ses¦volume» %ld, «isik¦light» %ld\n", (long)«ayar¦settings».«ses¦volume», (long)«ayar¦settings».«isik¦light»);
  }
  // «Her değişiklikte değil, değişiklikler bitince yaz.¦Do not write at every change, but when the changes are over.»
  if («degisti¦changedAt» && millis() - «degisti¦changedAt» > 3000) {
    «degisti¦changedAt» = 0;
    «kaydet¦save»(false);
  }
}
