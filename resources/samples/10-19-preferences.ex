name: «Tercihler¦Preferences_Store»
title: «Ayarları adıyla sakla (Preferences)¦Keep settings by name (Preferences)»
cat: network
boards: esp32
about: «Her ayar bir adla saklanır; adres hesabı yoktur ve programa yeni ayar eklemek eskileri bozmaz. Kütüphane yazmaları Flash'a yayar, program da yalnız değişen değeri yazar.¦Every setting is stored under a name: no addresses to work out, and adding a setting does not disturb the others. The library spreads the writes over the Flash, and the program writes only what has changed.»
try: «Monitörden ad=Mutfak, parlaklik=40 ya da sifirla gönder, sonra kartı yeniden başlat. WiFi parolası gibi gizli bilgiler burada şifresiz durur.¦Send name=Kitchen, brightness=40 or reset from the monitor, then restart the board. Secrets such as a WiFi password would lie here unencrypted.»
---
#include <Preferences.h>

Preferences «kayit¦store»;
String «ad¦name»;
int «parlaklik¦brightness»;

void «yukle¦load»() {
  // «İkinci değer varsayılandır: kayıt yoksa o gelir. Adlar en çok 15 harf.¦The second value is the default, used when nothing is stored. Names have at most 15 letters.»
  «ad¦name» = «kayit¦store».getString("«ad¦name»", "«isimsiz¦no name»");
  «parlaklik¦brightness» = «kayit¦store».getInt("«parlaklik¦brightness»", 50);
}

void «goster¦show»() {
  Serial.printf("«ad¦name»=%s, «parlaklik¦brightness»=%d, «acilis¦starts»=%lu, «bos yer¦free entries»=%u\n", «ad¦name».c_str(), «parlaklik¦brightness»,
                (unsigned long)«kayit¦store».getULong("«acilis¦starts»"), (unsigned)«kayit¦store».freeEntries());
}

void «isle¦handle»(const String &«satir¦line») {
  if («satir¦line» == "«sifirla¦reset»") {
    «kayit¦store».clear();
    «yukle¦load»();
    return «goster¦show»();
  }
  int i = «satir¦line».indexOf('=');
  String «anahtar¦key» = «satir¦line».substring(0, i), «deger¦value» = «satir¦line».substring(i + 1);
  if (i > 0 && «anahtar¦key» == "«ad¦name»" && «deger¦value».length() <= 30) {
    if («deger¦value» != «ad¦name») «kayit¦store».putString("«ad¦name»", «deger¦value»);
  } else if (i > 0 && «anahtar¦key» == "«parlaklik¦brightness»") {
    int p = constrain(«deger¦value».toInt(), 0, 100);
    if (p != «parlaklik¦brightness») «kayit¦store».putInt("«parlaklik¦brightness»", p);
  } else {
    Serial.println("«ad=..., parlaklik=0-100 ya da sifirla¦name=..., brightness=0-100 or reset»");
    return;
  }
  «yukle¦load»();  // «Belleği değil, gerçekten saklananı göster.¦Show what is really stored, not what is in memory.»
  «goster¦show»();
}

void setup() {
  Serial.begin(115200);
  if (!«kayit¦store».begin("«ayarlar¦settings»", false)) {  // «Her program kendi bölümünü kullanır; false: yazılabilir.¦Every program uses a section of its own; false: writing allowed.»
    Serial.println("«kayit alani acilamadi¦cannot open the store»");
    while (true) delay(1000);
  }
  «kayit¦store».putULong("«acilis¦starts»", «kayit¦store».getULong("«acilis¦starts»") + 1);
  «yukle¦load»();
  «goster¦show»();
}

void loop() {
  if (!Serial.available()) return;
  String «satir¦line» = Serial.readStringUntil('\n');
  «satir¦line».trim();
  if («satir¦line».length() > 0) «isle¦handle»(«satir¦line»);
}
