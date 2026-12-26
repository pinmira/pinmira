name: «Web_Sayfasi¦Web_Page»
title: «LED'i telefondan yönet¦Control the LED from a phone»
cat: network
boards: esp8266,esp32
about: «Kart kendi web sayfasını sunar. Aynı ağdaki telefon ya da bilgisayar tarayıcısından LED açılıp kapatılır.¦The board serves its own web page. A phone or computer on the same network switches the LED in the browser.»
try: «Ağ adını ve parolayı yaz, yükle, monitörde çıkan adresi tarayıcıda aç. Parolayı paylaştığın koda koyma.¦Enter network name and password, upload, and open the address from the monitor. Do not leave the password in code you share.»
---
#ifdef ESP8266
#include <ESP8266WebServer.h>
#include <ESP8266WiFi.h>
ESP8266WebServer «sunucu¦server»(80);
#else
#include <WebServer.h>
#include <WiFi.h>
WebServer «sunucu¦server»(80);
#endif
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
bool «acik¦on» = false;

void «sayfa¦page»() {
  String h = F("<meta name=viewport content='width=device-width'><body style='font:24px sans-serif;text-align:center'><p>LED: ");
  h += «acik¦on» ? F("«acik¦on»") : F("«kapali¦off»");
  h += F("</p><form method=post action=/led><button style='font-size:32px'>«Degistir¦Switch»</button></form>");
  «sunucu¦server».send(200, "text/html; charset=utf-8", h);
}
void «degistir¦toggle»() {
  «acik¦on» = !«acik¦on»;
  digitalWrite(LED_BUILTIN, «acik¦on» ? LOW : HIGH);  // «ESP8266 kartlarında LED ters çalışır.¦On ESP8266 boards the LED is inverted.»
  «sunucu¦server».sendHeader("Location", "/");
  «sunucu¦server».send(303);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  digitalWrite(LED_BUILTIN, HIGH);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  Serial.print("\nhttp://");
  Serial.println(WiFi.localIP());
  «sunucu¦server».on("/", HTTP_GET, «sayfa¦page»);
  «sunucu¦server».on("/led", HTTP_POST, «degistir¦toggle»);
  «sunucu¦server».begin();
}

void loop() {
  «sunucu¦server».handleClient();
}
