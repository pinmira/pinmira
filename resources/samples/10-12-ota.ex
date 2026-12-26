name: «Kablosuz_Guncelleme¦OTA_Update»
title: «Programı WiFi üzerinden yükle (OTA)¦Upload over WiFi (OTA)»
cat: network
boards: esp8266,esp32
about: «İlk yükleme USB ile yapılır, sonrakiler kablosuz. Parola şart: o olmadan ağdaki herkes kartına kendi programını yazabilir. Bu yüzden örnek, OTA_PAROLA değiştirilene kadar güncellemeyi açmaz.¦The first upload goes over USB, later ones through the air. A password is a must: without it, anybody in the network could put their own program on your board. That is why the example keeps updates switched off until OTA_PASSWORD has been changed.»
try: «Yükledikten sonra port listesinde kartın ağ portunu seç ve YANIP_SONME değerini değiştirip kablosuz yükle. Kendi ağının dışına açma.¦After the first upload choose the network port of the board in the port list, change BLINK_MS and upload through the air. Never open this to the internet.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif
#include <ArduinoOTA.h>
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const char *«KOLAY_PAROLA¦PLACEHOLDER» = "«beni-degistir¦change-me»";
const char *«OTA_PAROLA¦OTA_PASSWORD» = "«beni-degistir¦change-me»";
const unsigned long «YANIP_SONME¦BLINK_MS» = 500;
bool «otaAcik¦otaReady» = false;

void «otaBaslat¦startOta»() {
  if (strcmp(«OTA_PAROLA¦OTA_PASSWORD», «KOLAY_PAROLA¦PLACEHOLDER») == 0) {
    Serial.println("«OTA kapali: once OTA_PAROLA icin kendi parolani yaz.¦OTA is off: put your own password into OTA_PASSWORD first.»");
    return;
  }
  ArduinoOTA.setHostname("«kart-ota¦board-ota»");
  ArduinoOTA.setPassword(«OTA_PAROLA¦OTA_PASSWORD»);
  ArduinoOTA.onStart([]() {
    // «Yazma sırasında loop() durur: röle, motor ve ısıtıcıyı burada kapat.¦loop() stands still during the update: switch off relays, motors and heaters here.»
    digitalWrite(LED_BUILTIN, LOW);
    Serial.println("«guncelleme basladi¦update started»");
  });
  ArduinoOTA.onProgress([](unsigned int «yazilan¦done», unsigned int «toplam¦total») {
    static unsigned int «onceki¦last» = 101;
    unsigned int «yuzde¦percent» = «yazilan¦done» / («toplam¦total» / 100 + 1);
    if («yuzde¦percent» / 10 == «onceki¦last» / 10) return;
    «onceki¦last» = «yuzde¦percent»;
    Serial.printf("%u%%\n", «yuzde¦percent»);
  });
  ArduinoOTA.onEnd([]() { Serial.println("«bitti, yeniden basliyor¦done, restarting»"); });
  ArduinoOTA.onError([](ota_error_t e) {  // «Yarıda kalan yükleme zarar vermez: eski program çalışmaya devam eder.¦An upload that breaks off does no harm: the old program keeps running.»
    Serial.println(e == OTA_AUTH_ERROR ? "«yanlis parola¦wrong password»" : "«guncelleme yarida kaldi¦update failed»");
  });
  ArduinoOTA.begin();
  «otaAcik¦otaReady» = true;
  Serial.printf("«OTA hazir¦OTA ready»: %s\n", WiFi.localIP().toString().c_str());
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  Serial.println();
  «otaBaslat¦startOta»();
}

void loop() {
  // «Sık çağrılmalı: uzun delay() kullanan bir programa kablosuz ulaşılamaz.¦Must be called often: a program with a long delay() cannot be reached over the air.»
  if («otaAcik¦otaReady») ArduinoOTA.handle();
  digitalWrite(LED_BUILTIN, millis() / «YANIP_SONME¦BLINK_MS» % 2);
}
