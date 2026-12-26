name: «Teensy_Kara_Kutu¦Teensy_Black_Box»
title: «Teensy 4: Program nerede çöktü? (CrashReport)¦Teensy 4: Where did the program crash? (CrashReport)»
cat: families
boards: teensy
about: «Çoğu kart çöken programı sessizce dondurur. Teensy 4 ise hatayı yakalar, adresi ve nedeni RAM'e yazar, sekiz saniye sonra yeniden başlar ve sorarsan anlatır. “Ekmek kırıntıları” (breadcrumb), çökmeden önce programın hangi işte ve hangi değerle uğraştığını saklar. Bu rapor yalnız Teensy 4.0, 4.1 ve MicroMod'da vardır.¦Most boards just freeze when a program crashes. A Teensy 4 catches the fault, stores its address and cause in RAM, restarts after eight seconds and tells you about it if you ask. The “breadcrumbs” keep what the program was doing, and with which value, just before the crash. This report exists only on Teensy 4.0, 4.1 and MicroMod.»
try: «Monitörden n gönder (boş adrese yazar), sekiz saniye bekle ve raporu oku: 1. kırıntı hangi işte, 2. kırıntı kaçıncı turda çöktüğünü söyler. o ile var olmayan bir adresi okut ve iki raporu karşılaştır.¦Send n from the monitor (writes to an empty address), wait eight seconds and read the report: breadcrumb 1 tells in which job it crashed, breadcrumb 2 in which round. Send r to read an address that does not exist and compare the two reports.»
---
#include <EEPROM.h>
#ifndef __IMXRT1062__
#error «CrashReport yalniz Teensy 4.x kartlarinda vardir.¦CrashReport exists only on Teensy 4.x boards.»
#endif

enum «Is¦Job» { «OLCUM¦MEASURE» = 1, «HESAP¦COMPUTE», «KOMUT¦COMMAND» };
const int «SAYAC_YERI¦COUNTER_AT» = 0;

// «Kırıntı 1: hangi iş, kırıntı 2: kaçıncı tur. Altı kırıntı vardır ve bırakmak çok az zaman alır.¦Breadcrumb 1: which job, breadcrumb 2: which round. There are six, and dropping one takes very little time.»
void «iz¦trace»(«Is¦Job» «is¦job», uint32_t «tur¦round») {
  CrashReport.breadcrumb(1, «is¦job»);
  CrashReport.breadcrumb(2, «tur¦round»);
}

void «raporla¦report»() {
  uint32_t «sayi¦count»;
  EEPROM.get(«SAYAC_YERI¦COUNTER_AT», «sayi¦count»);
  if («sayi¦count» > 100000) «sayi¦count» = 0;  // «Yeni kartta bütün bitler 1'dir, bu da çok büyük bir sayıdır.¦On a new board all bits are 1, which is a very large number.»
  if (CrashReport) {
    EEPROM.put(«SAYAC_YERI¦COUNTER_AT», ++«sayi¦count»);
    Serial.print(CrashReport);
    Serial.println("«kirinti 1: 1 = olcum, 2 = hesap, 3 = komut; kirinti 2: tur¦breadcrumb 1: 1 = measure, 2 = compute, 3 = command; breadcrumb 2: round»");
  } else {
    Serial.println("«son calismada cokme yok¦no crash in the last run»");
  }
  Serial.printf("«bugune kadar cokme¦crashes so far»: %lu\n", «sayi¦count»);
}

float «olc¦measure»() {
  return analogRead(A0) * 3.3f / 1023;
}

void setup() {
  Serial.begin(115200);
  while (!Serial && millis() < 5000) {}  // «Monitör açılana kadar en çok 5 saniye bekle.¦Wait for the monitor, 5 seconds at most.»
  «raporla¦report»();
}

void loop() {
  static uint32_t «tur¦round» = 0;
  static float «ortalama¦mean» = 0;
  «tur¦round»++;

  «iz¦trace»(«OLCUM¦MEASURE», «tur¦round»);
  float v = «olc¦measure»();

  «iz¦trace»(«HESAP¦COMPUTE», «tur¦round»);
  «ortalama¦mean» += (v - «ortalama¦mean») / 10;

  «iz¦trace»(«KOMUT¦COMMAND», «tur¦round»);
  // «Adresler derleyicinin göremeyeceği değişkenlerdedir; yoksa hatayı önceden bildirirdi.¦The addresses are in variables that the compiler cannot see through; otherwise it would complain beforehand.»
  volatile uint32_t «bos¦empty» = 0, «yok¦nowhere» = 0x90000000;
  int c = Serial.read();
  if (c == 'n') *(volatile uint32_t *)«bos¦empty» = 1;
  if (c == '«o¦r»') Serial.println(*(volatile uint32_t *)«yok¦nowhere»);

  if («tur¦round» % 10 == 0) Serial.printf("«tur¦round» %lu, %.2f V\n", «tur¦round», «ortalama¦mean»);
  delay(100);
}
