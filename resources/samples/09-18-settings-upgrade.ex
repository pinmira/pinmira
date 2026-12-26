name: «Ayar_Yukseltme¦Settings_Upgrade»
title: «Güncelleme ayarları silmesin¦An update must not lose the settings»
cat: design
boards: avr
about: «Yeni sürümde ayar yapısı büyüyünce eski kayıt artık okunamaz; çoğu program o zaman her şeyi sıfırlar. Burada eski kayıt tanınır ve her sürüm yalnız bir sonrakine çevrilir: 1 → 2 → 3. Yeni bir sürüm için tek bir çevirme adımı yazarsın.¦When a new version needs a larger settings record, the old one can no longer be read, and many programs then reset everything. Here the old record is recognised and every version is only turned into the next one: 1 → 2 → 3. For a new version you write just one more step.»
try: «Monitörden 1 gönder: birinci sürümün kaydı yazılır ve program yeni açılmış gibi yükler. Parlaklık 80 kalır, yeni alanlar varsayılanı alır. Sonra 2 gönder.¦Send 1 from the monitor: a record of version 1 is written and loaded as if the board had just started. The brightness stays 80, the new fields get their defaults. Then send 2.»
---
#include <EEPROM.h>

// «Yayımlanmış bir yapı bir daha değişmez; yenisi yanına eklenir.¦A record that has been released never changes; the new one is added beside it.»
struct «Kayit1¦Record1» {
  byte «surum¦version»;
  int «parlaklik¦brightness»;
};
struct «Kayit2¦Record2» {
  byte «surum¦version»;
  int «parlaklik¦brightness», «sonmeDk¦offMinutes»;
};
struct «Kayit3¦Record3» {
  byte «surum¦version»;
  int «parlaklik¦brightness», «sonmeDk¦offMinutes»;
  char «ad¦name»[8];
};
const «Kayit3¦Record3» «VARSAYILAN¦DEFAULTS» = {3, 50, 10, "«lamba¦lamp»"};
«Kayit3¦Record3» «ayar¦settings»;

template <class T> byte «toplam¦sum»(const T &x) {
  const byte *p = (const byte *)&x;
  byte t = 0x5A;  // «Boş bir EEPROM geçerli sayılmasın.¦An empty EEPROM must not count as valid.»
  for (size_t i = 0; i < sizeof(T); i++) t = t * 31 + p[i];
  return t;
}

// «Denetim baytı kaydın hemen arkasında durur; her sürümün boyu farklı olduğu için yeri de farklıdır.¦The check byte follows the record; since every version has another size, its place differs, too.»
template <class T> bool «oku¦load»(T &x, byte «surum¦version») {
  EEPROM.get(0, x);
  return x.«surum¦version» == «surum¦version» && EEPROM.read(sizeof(T)) == «toplam¦sum»(x);
}
template <class T> void «yaz¦store»(const T &x) {
  EEPROM.put(0, x);
  EEPROM.update(sizeof(T), «toplam¦sum»(x));
}

«Kayit2¦Record2» «cevir¦upgrade»(const «Kayit1¦Record1» &e) {
  return {2, e.«parlaklik¦brightness», «VARSAYILAN¦DEFAULTS».«sonmeDk¦offMinutes»};  // «Sönme süresi 2. sürümde geldi.¦The off time came with version 2.»
}
«Kayit3¦Record3» «cevir¦upgrade»(const «Kayit2¦Record2» &e) {
  «Kayit3¦Record3» y = «VARSAYILAN¦DEFAULTS»;  // «Ad 3. sürümde geldi; diğerleri taşınır.¦The name came with version 3; the others move over.»
  y.«parlaklik¦brightness» = e.«parlaklik¦brightness»;
  y.«sonmeDk¦offMinutes» = e.«sonmeDk¦offMinutes»;
  return y;
}

void «yukle¦start»() {
  «Kayit1¦Record1» k1;
  «Kayit2¦Record2» k2;
  if («oku¦load»(«ayar¦settings», 3)) {
    Serial.print("«surum 3 okundu¦version 3 loaded»");
  } else {
    if («oku¦load»(k2, 2)) {
      Serial.print("«surum 2 bulundu, cevrildi¦version 2 found, upgraded»");
      «ayar¦settings» = «cevir¦upgrade»(k2);
    } else if («oku¦load»(k1, 1)) {
      Serial.print("«surum 1 bulundu, cevrildi¦version 1 found, upgraded»");
      «ayar¦settings» = «cevir¦upgrade»(«cevir¦upgrade»(k1));
    } else {
      Serial.print("«kayit yok, varsayilanlar¦no record, defaults»");
      «ayar¦settings» = «VARSAYILAN¦DEFAULTS»;
    }
    «yaz¦store»(«ayar¦settings»);
  }
  Serial.print("«: parlaklik¦: brightness» ");
  Serial.print(«ayar¦settings».«parlaklik¦brightness»);
  Serial.print(", «sonme¦off after» ");
  Serial.print(«ayar¦settings».«sonmeDk¦offMinutes»);
  Serial.print(" «dk, ad¦min, name» ");
  Serial.println(«ayar¦settings».«ad¦name»);
}

void setup() {
  Serial.begin(115200);
  «yukle¦start»();
}

void loop() {
  // «Deneme: eski bir programın bıraktığı kaydı taklit eder.¦Test: imitates a record left by an older program.»
  int c = Serial.read();
  if (c == '1') «yaz¦store»(«Kayit1¦Record1»{1, 80});
  else if (c == '2') «yaz¦store»(«Kayit2¦Record2»{2, 30, 45});
  else return;
  Serial.print("«eski kayit yazildi, surum¦old record written, version» ");
  Serial.println((char)c);
  «yukle¦start»();
}
