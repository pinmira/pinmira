name: «Kalici_Ayarlar¦Saved_Settings»
title: «Ayarları kalıcı sakla (EEPROM)¦Keep settings (EEPROM)»
cat: memory
boards: avr
about: «EEPROM elektrik kesilince silinmez ama her hücre yaklaşık 100.000 yazmaya dayanır. Kayıt sürüm ve denetim koduyla saklanır; ilk açılışta ya da bozulmada varsayılana döner.¦EEPROM keeps its content without power, but each cell lasts about 100,000 writes. The record has a version and a check code; on first start or damage it goes back to defaults.»
try: «Monitörden + ve - gönder, simülatörü durdurup başlat. Değer kalır. Sıfırdan başlamak için “EEPROM’u boşalt” düğmesine bas.¦Send + and - from the monitor. The value is still there. Press “Clear the EEPROM” to start afresh.»
---
#include <EEPROM.h>

const byte «SURUM¦VERSION» = 1;
struct «Ayar¦Settings» {
  byte «surum¦version»;
  int «parlaklik¦brightness»;
  byte «denetim¦check»;
} «ayar¦settings»;

byte «topla¦sum»(const «Ayar¦Settings» &a) {
  const byte *p = (const byte *)&a;
  byte t = 0x5A;  // «Boş EEPROM (hep 0xFF) geçerli sayılmasın.¦So that an empty EEPROM, all 0xFF, is not taken as valid.»
  for (size_t i = 0; i < sizeof(a) - 1; i++) t = t * 31 + p[i];
  return t;
}

void «kaydet¦save»() {
  «ayar¦settings».«denetim¦check» = «topla¦sum»(«ayar¦settings»);
  EEPROM.put(0, «ayar¦settings»);  // «Yalnız değişen baytlar yazılır.¦Writes only bytes that changed.»
}

void setup() {
  Serial.begin(115200);
  EEPROM.get(0, «ayar¦settings»);
  if («ayar¦settings».«surum¦version» != «SURUM¦VERSION» || «ayar¦settings».«denetim¦check» != «topla¦sum»(«ayar¦settings»)) {
    «ayar¦settings».«surum¦version» = «SURUM¦VERSION»;
    «ayar¦settings».«parlaklik¦brightness» = 50;
    «kaydet¦save»();
    Serial.println("«varsayilan ayarlar yazildi¦default settings written»");
  }
  Serial.println(«ayar¦settings».«parlaklik¦brightness»);
}

void loop() {
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c != '+' && c != '-') return;
  «ayar¦settings».«parlaklik¦brightness» = constrain(«ayar¦settings».«parlaklik¦brightness» + (c == '+' ? 10 : -10), 0, 100);
  «kaydet¦save»();
  Serial.println(«ayar¦settings».«parlaklik¦brightness»);
}
