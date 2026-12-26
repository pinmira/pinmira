name: «Hata_Kaydi¦Fault_Record»
title: «Yeniden başlatmayı atlatan hata kaydı¦A fault record that survives the restart»
cat: design
boards: avr
about: «GEREKLI() satırı, olmaması gereken bir durumu yakalar, nerede olduğunu not eder ve kartı yeniden başlatır. Not, açılışta silinmeyen bir bellek köşesinde durur; böylece ertesi gün bile neyin bozulduğunu öğrenirsin. Elektrik kesilince kaybolur.¦The REQUIRE() line catches a state that must never happen, notes where it was and restarts the board. The note is kept in a corner of the memory that is not cleared at the start, so even the next day you learn what went wrong. It is lost when the power is cut.»
try: «Monitörden x gönder: program dizinin dışına yazmaya kalkar, kart yeniden başlar ve satır numarasını söyler. Üç kez üst üste yaparsan durur ve seni bekler.¦Send x from the monitor: the program tries to write outside an array, the board restarts and tells you the line number. Do it three times in a row and it stops and waits for you.»
---
#include <avr/wdt.h>

struct «Hata¦Fault» {
  unsigned int «satir¦line», «kez¦times»;
  unsigned long «calisma¦uptime»;  // ms
  unsigned int «denetim¦check»;
};
«Hata¦Fault» «hata¦fault» __attribute__((section(".noinit")));  // «Derleyici bu bölümü açılışta sıfırlamaz.¦The compiler does not clear this section at the start.»

unsigned int «denetimHesapla¦checkOf»(const «Hata¦Fault» &h) {
  return h.«satir¦line» * 31 ^ h.«kez¦times» * 7 ^ (unsigned int)h.«calisma¦uptime» ^ 0xA55A;
}

void «kaydetVeBasla¦noteAndRestart»(unsigned int «satir¦line») {
  «hata¦fault».«satir¦line» = «satir¦line»;
  «hata¦fault».«kez¦times»++;
  «hata¦fault».«calisma¦uptime» = millis();
  «hata¦fault».«denetim¦check» = «denetimHesapla¦checkOf»(«hata¦fault»);
  wdt_enable(WDTO_15MS);  // «Bekçi köpeği 15 ms sonra çipi gerçekten baştan başlatır.¦The watchdog truly restarts the chip after 15 ms.»
  while (true) {}
}

// «Doğru olması gerekeni yaz. __LINE__ bu satırın numarasıdır.¦Write down what has to be true. __LINE__ is the number of this line.»
#define «GEREKLI¦REQUIRE»(x) do { if (!(x)) «kaydetVeBasla¦noteAndRestart»(__LINE__); } while (0)

int «olcum¦data»[10];

void «yaz¦store»(int «yer¦place», int «deger¦value») {
  «GEREKLI¦REQUIRE»(«yer¦place» >= 0 && «yer¦place» < 10);  // «Bu satır olmasa komşu değişkenler sessizce bozulurdu.¦Without this line, other variables would be damaged silently.»
  «olcum¦data»[«yer¦place»] = «deger¦value»;
}

void setup() {
  MCUSR = 0;
  wdt_disable();  // «Yoksa kart hiç durmadan yeniden başlar.¦Otherwise the board would restart for ever.»
  Serial.begin(115200);

  // «Elektrik yeni geldiyse bu köşede rastgele değerler vardır ve denetim tutmaz.¦After a power-up this corner holds random values and the check does not match.»
  if («hata¦fault».«denetim¦check» != «denetimHesapla¦checkOf»(«hata¦fault»)) {
    memset(&«hata¦fault», 0, sizeof(«hata¦fault»));
    «hata¦fault».«denetim¦check» = «denetimHesapla¦checkOf»(«hata¦fault»);
  }
  if («hata¦fault».«kez¦times») {
    Serial.print("«son hata: satir¦last fault: line» ");
    Serial.print(«hata¦fault».«satir¦line»);
    Serial.print(", «acilistan¦after» ");
    Serial.print(«hata¦fault».«calisma¦uptime»);
    Serial.print(" «ms sonra, kez¦ms, times»: ");
    Serial.println(«hata¦fault».«kez¦times»);
  }
  if («hata¦fault».«kez¦times» >= 3) {  // «Aynı hatayla sonsuza kadar açılıp kapanma.¦Do not restart for ever with the same fault.»
    Serial.println("«cok fazla hata: devam icin d gonder¦too many faults: send c to go on»");
    while (Serial.read() != '«d¦c»') {}
    «hata¦fault».«kez¦times» = 0;
    «hata¦fault».«denetim¦check» = «denetimHesapla¦checkOf»(«hata¦fault»);
  }
  Serial.println("«calisiyor¦running»");
}

void loop() {
  static int «sira¦index» = 0;
  static unsigned long «son¦last» = 0;
  if (millis() - «son¦last» >= 100) {
    «son¦last» = millis();
    «yaz¦store»(«sira¦index», analogRead(A0));
    «sira¦index» = («sira¦index» + 1) % 10;
  }
  if (Serial.read() == 'x') «yaz¦store»(12, 0);  // «Hatalı bir hesap yer 12'yi verdi.¦A wrong calculation came up with place 12.»
}
