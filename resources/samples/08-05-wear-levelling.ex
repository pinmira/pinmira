name: «EEPROM_Omrunu_Uzat¦Wear_Levelling»
title: «EEPROM ömrünü 32 kat uzat¦Make the EEPROM last 32 times longer»
cat: memory
boards: avr
about: «Bir EEPROM hücresi yaklaşık 100.000 yazmaya dayanır; hep aynı yere yazarsan orası ölür. Burada her kayıt sıradaki göze gider ve bir sıra numarası taşır; açılışta en büyük numaralı sağlam kayıt okunur. Yazarken elektrik kesilirse bir önceki kayıt durur.¦An EEPROM cell lasts about 100,000 writes; writing to the same place all the time wears it out. Here each record goes to the next slot and carries a number; at the start the valid record with the highest number is used. If the power fails while writing, the record before it is still there.»
try: «Monitörden birkaç kez + gönder ve göz numarasının ilerlediğini gör. Durdurup başlatınca değer kalır; sıfırdan başlamak için “EEPROM’u boşalt” düğmesine bas.¦Send + a few times from the monitor and see the slot move on. The value survives a restart; press “Clear the EEPROM” to start afresh.»
---
#include <EEPROM.h>

struct «Kayit¦Record» {
  unsigned long «no¦number»;  // «Her kayıtta bir artar.¦Goes up by one with every record.»
  long «deger¦value»;
  byte «denetim¦check»;
};
const int «GOZ¦SLOTS» = 32;
«Kayit¦Record» «son¦latest» = {0, 0, 0};
int «goz¦slot» = -1;

byte «topla¦sum»(const «Kayit¦Record» &k) {
  const byte *p = (const byte *)&k;
  byte t = 0x5A;  // «Boş EEPROM geçerli sayılmasın.¦An empty EEPROM must not count as valid.»
  for (size_t i = 0; i < offsetof(«Kayit¦Record», «denetim¦check»); i++) t = t * 31 + p[i];
  return t;
}

void «bul¦findLatest»() {
  for (int i = 0; i < «GOZ¦SLOTS»; i++) {
    «Kayit¦Record» k;
    EEPROM.get(i * sizeof(«Kayit¦Record»), k);
    if (k.«denetim¦check» != «topla¦sum»(k) || k.«no¦number» <= «son¦latest».«no¦number») continue;
    «son¦latest» = k;
    «goz¦slot» = i;
  }
}

void «kaydet¦save»(long «deger¦value») {
  «goz¦slot» = («goz¦slot» + 1) % «GOZ¦SLOTS»;
  «son¦latest».«no¦number»++;
  «son¦latest».«deger¦value» = «deger¦value»;
  «son¦latest».«denetim¦check» = «topla¦sum»(«son¦latest»);
  EEPROM.put(«goz¦slot» * sizeof(«Kayit¦Record»), «son¦latest»);
}

void «yaz¦show»() {
  Serial.print("«deger¦value» ");
  Serial.print(«son¦latest».«deger¦value»);
  Serial.print(", «kayit¦record» ");
  Serial.print(«son¦latest».«no¦number»);
  Serial.print(", «goz¦slot» ");
  Serial.println(«goz¦slot»);
}

void setup() {
  Serial.begin(115200);
  «bul¦findLatest»();
  if («goz¦slot» < 0) Serial.println("«kayit yok¦no record»");
  else «yaz¦show»();
}

void loop() {
  if (Serial.read() != '+') return;
  «kaydet¦save»(«son¦latest».«deger¦value» + 1);
  «yaz¦show»();
}
