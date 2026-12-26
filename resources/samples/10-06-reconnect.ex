name: «WiFi_Kopunca_Baglan¦WiFi_Reconnect»
title: «Kopan WiFi'ye geri bağlan¦Come back after WiFi is lost»
cat: network
boards: esp8266,esp32
about: «Bağlantıyı bir durum makinesi yürütür; program bu sırada hiç durmaz. Her başarısız denemeden sonra iki kat uzun beklenir, böylece kapalı bir modem boşuna aranmaz ve pil boşalmaz.¦A state machine looks after the connection while the rest of the program keeps running. After every failure it waits twice as long, so it does not waste power calling a router that is switched off.»
try: «Kart bağlıyken modemi kapat ve bekleme sürelerinin nasıl uzadığını izle; LED hiç takılmaz. Parolayı paylaştığın koda koyma.¦Switch the router off while the board is connected and watch the waits get longer; the LED never stutters. Do not leave the password in code you share.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»

enum «Durum¦State» { «BEKLIYOR¦WAITING», «BAGLANIYOR¦CONNECTING», «BAGLI¦ONLINE» };
«Durum¦State» «durum¦state» = «BEKLIYOR¦WAITING»;
unsigned long «giris¦entered» = 0, «bekleme¦holdOff» = 0;  // «0: ilk deneme hemen¦0: first attempt at once»
int «deneme¦failures» = 0;

void «gec¦enter»(«Durum¦State» «yeni¦next») {
  «durum¦state» = «yeni¦next»;
  «giris¦entered» = millis();
}

void «birazBekle¦backOff»(const char *«neden¦reason») {
  // «1, 2, 4 ... 64 saniye. Rastgele ek, elektrik gelince bütün kartların aynı anda aramasını önler.¦1, 2, 4 ... 64 seconds. The random extra keeps all boards from calling at the same moment after a power cut.»
  «bekleme¦holdOff» = (1000UL << «deneme¦failures») + random(1000);
  if («deneme¦failures» < 6) «deneme¦failures»++;
  WiFi.disconnect();
  Serial.printf("%s, «%lu ms sonra yeniden¦next try in %lu ms»\n", «neden¦reason», «bekleme¦holdOff»);
  «gec¦enter»(«BEKLIYOR¦WAITING»);
}

void «wifiyeBak¦keepWifi»() {
  bool «bagli¦connected» = WiFi.status() == WL_CONNECTED;
  unsigned long «gecen¦passed» = millis() - «giris¦entered»;
  switch («durum¦state») {
    case «BEKLIYOR¦WAITING»:
      if («gecen¦passed» < «bekleme¦holdOff») break;
      WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
      «gec¦enter»(«BAGLANIYOR¦CONNECTING»);
      break;
    case «BAGLANIYOR¦CONNECTING»:
      if («bagli¦connected») {
        Serial.printf("«baglandi¦connected»: %s, %d dBm\n", WiFi.localIP().toString().c_str(), (int)WiFi.RSSI());
        «deneme¦failures» = 0;
        «gec¦enter»(«BAGLI¦ONLINE»);
      } else if («gecen¦passed» > 15000) {
        «birazBekle¦backOff»(WiFi.status() == WL_NO_SSID_AVAIL ? "«ag bulunamadi¦network not found»" : "«baglanamadi¦could not connect»");
      }
      break;
    case «BAGLI¦ONLINE»:
      if (!«bagli¦connected») «birazBekle¦backOff»("«baglanti koptu¦connection lost»");
      break;
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  WiFi.persistent(false);        // «Ağ bilgisi koddan geliyor; her seferinde Flash'a yazma.¦The network comes from the code; do not write it to Flash each time.»
  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(false);  // «Yeniden bağlanmayı bu program yönetir.¦This program does the reconnecting.»
}

void loop() {
  «wifiyeBak¦keepWifi»();
  // «Asıl işin burada; bağlantı olsa da olmasa da sürer.¦Your real work goes here and carries on with or without a connection.»
  digitalWrite(LED_BUILTIN, millis() / 250 % 2);
  delay(1);
}
