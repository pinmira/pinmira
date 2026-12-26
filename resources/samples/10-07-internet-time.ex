name: «Internet_Saati¦Internet_Time»
title: «Saati internetten al (NTP)¦Get the time from the internet (NTP)»
cat: network
boards: esp8266,esp32
about: «Kart saati bir zaman sunucusundan alır ve Türkiye saatine çevirir. Sonra kendisi sayar, birkaç saatte bir de sunucuya bakıp düzeltir; pilli saat modülü gerekmez.¦The board gets the time from a time server and turns it into London time, summer time included. Then it counts by itself and corrects its clock every few hours; no clock module with a battery needed.»
try: «Bölgeyi CET-1CEST,M3.5.0,M10.5.0/3 yap: Berlin saati, yaz saati geçişleriyle birlikte. Parolayı paylaştığın koda koyma.¦Set the zone to CET-1CEST,M3.5.0,M10.5.0/3 for Berlin or <+03>-3 for Istanbul. Do not leave the password in code you share.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif
#include <time.h>

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
// «Türkiye bütün yıl UTC+3'tür. Eksi işareti şaşırtmasın: POSIX yazımı "UTC'ye varmak için ne eklenir" diye sorar.¦The rule names both offsets and the two switching days: last Sunday in March and in October.»
const char *«BOLGE¦ZONE» = "«<+03>-3¦GMT0BST,M3.5.0/1,M10.5.0»";
const char *const «GUN¦DAY»[] = {"«Pazar¦Sunday»", "«Pazartesi¦Monday»", "«Sali¦Tuesday»", "«Carsamba¦Wednesday»", "«Persembe¦Thursday»", "«Cuma¦Friday»", "«Cumartesi¦Saturday»"};

void setup() {
  Serial.begin(115200);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  Serial.println();
  configTzTime(«BOLGE¦ZONE», "0.pool.ntp.org", "1.pool.ntp.org");  // «Beklemez; cevap arka planda gelir.¦Does not wait; the answer arrives in the background.»
}

void loop() {
  delay(1000);
  time_t «simdi¦now» = time(nullptr);
  if («simdi¦now» < 1700000000) {  // «1970'ten başlayan bir saat daha ayarlanmamıştır.¦A clock that still starts in 1970 has not been set yet.»
    Serial.println("«saat bekleniyor...¦waiting for the time...»");
    return;
  }
  struct tm t;
  localtime_r(&«simdi¦now», &t);
  Serial.printf("%02d.%02d.%04d %02d:%02d:%02d %s%s\n", t.tm_mday, t.tm_mon + 1, t.tm_year + 1900, t.tm_hour, t.tm_min, t.tm_sec, «GUN¦DAY»[t.tm_wday],
                t.tm_isdst > 0 ? " («yaz saati¦summer time»)" : "");
}
