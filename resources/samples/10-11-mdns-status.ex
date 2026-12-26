name: «Durum_Sayfasi¦Status_Page»
title: «Adıyla açılan durum sayfası (mDNS)¦A status page with a name (mDNS)»
cat: network
boards: esp8266,esp32
about: «Modemin verdiği adres değişebilir, ad değişmez: sayfa ağdaki bilgisayar ve telefonlardan http://kart.local ile açılır. Tarayıcı sayfayı beş saniyede bir kendisi yeniler; çalışma süresi, sinyal ve boş bellek uzaktan görünür. Parola sormaz, yalnız ev ağı içindir.¦The address given by the router may change, the name does not: computers and phones in the network open the page as http://board.local. The browser reloads it every five seconds and shows uptime, signal and free memory. There is no login, so keep it inside your home network.»
try: «Sayfayı aç, kartı modemden uzaklaştır ve sinyalin düşüşünü izle. Aynı ağda iki kart varsa birinin AD değerini değiştir.¦Open the page, carry the board away from the router and watch the signal drop. With two boards in one network, change NAME on one of them.»
---
#ifdef ESP8266
#include <ESP8266WebServer.h>
#include <ESP8266WiFi.h>
#include <ESP8266mDNS.h>
ESP8266WebServer «sunucu¦server»(80);
#else
#include <ESPmDNS.h>
#include <WebServer.h>
#include <WiFi.h>
WebServer «sunucu¦server»(80);
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const char *«AD¦NAME» = "«kart¦board»";

void «sayfa¦page»() {
  unsigned long s = millis() / 1000;
  char h[512];
  snprintf(h, sizeof(h),
           "<!doctype html><meta charset=utf-8><meta http-equiv=refresh content=5><meta name=viewport content='width=device-width'>"
           "<body style='font:22px sans-serif;margin:2em'><h3>%s</h3><table cellpadding=6>"
           "<tr><td>«Calisma suresi¦Uptime»<td>%lu «sa¦h» %02lu «dk¦min» %02lu «sn¦s»"
           "<tr><td>«Sinyal¦Signal»<td>%d dBm"
           "<tr><td>«Bos bellek¦Free memory»<td>%lu «bayt¦bytes»</table>",
           «AD¦NAME», s / 3600, s / 60 % 60, s % 60, (int)WiFi.RSSI(), (unsigned long)ESP.getFreeHeap());
  «sunucu¦server».sendHeader("Cache-Control", "no-store");  // «Tarayıcı eski sayfayı göstermesin.¦So that the browser never shows an old page.»
  «sunucu¦server».send(200, "text/html", h);
}

void setup() {
  Serial.begin(115200);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  «sunucu¦server».on("/", «sayfa¦page»);
  «sunucu¦server».begin();
  Serial.printf("\nhttp://%s\n", WiFi.localIP().toString().c_str());  // «Bazı eski telefonlar .local adlarını bilmez; o zaman bu adresi yaz.¦Some older phones do not know .local names; use this address then.»
  if (MDNS.begin(«AD¦NAME»)) {
    MDNS.addService("http", "tcp", 80);  // «Ağdaki cihazları listeleyen programlar da bulsun.¦Lets programs that list the devices in a network find it.»
    Serial.printf("http://%s.local\n", «AD¦NAME»);
  } else {
    Serial.println("«mDNS baslamadi¦mDNS did not start»");
  }
}

void loop() {
#ifdef ESP8266
  MDNS.update();  // «ESP32'de bunu arka plandaki bir görev yapar.¦On an ESP32 a background task does this.»
#endif
  «sunucu¦server».handleClient();
  delay(1);
}
