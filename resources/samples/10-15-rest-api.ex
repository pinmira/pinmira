name: «REST_Lamba¦REST_Lamp»
title: «REST arayüzü: GET ve POST (JSON)¦REST API: GET and POST (JSON)»
cat: network
boards: esp8266,esp32
about: «Başka programlar lambayı bir adres üzerinden okur (GET) ve değiştirir (POST). Gelen her değer denetlenir; yanlış istek 400 kodu ve nedeniyle geri çevrilir. Birkaç düz alan için JSON elle çözülebilir, iç içe veride ArduinoJson kullan. Oturum açma yoktur: yalnız ev ağında kullan.¦Other programs read the lamp (GET) and change it (POST) through one address. Every incoming value is checked, and a wrong request is refused with code 400 and the reason. A few flat fields can be read by hand; use ArduinoJson for nested data. There is no login: use it in your home network only.»
try: «Bilgisayarında, adresi monitördekiyle değiştirerek: curl -H "Content-Type: application/json" -d "{\"parlaklik\":30}" http://192.168.1.50/api/lamba. Sonra 300 gönder ve cevaba bak.¦On your computer, with the address from the monitor: curl -H "Content-Type: application/json" -d "{\"brightness\":30}" http://192.168.1.50/api/lamp. Then send 300 and look at the answer.»
---
#ifdef ESP8266
#include <ESP8266WebServer.h>
#include <ESP8266WiFi.h>
ESP8266WebServer «sunucu¦server»(80);
const bool «TERS¦INVERTED» = true;  // «Bu kartlarda LED ters çalışır.¦The LED of these boards is inverted.»
#else
#include <WebServer.h>
#include <WiFi.h>
WebServer «sunucu¦server»(80);
const bool «TERS¦INVERTED» = false;
#endif
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

enum «Sonuc¦Result» { «YOK¦MISSING», «TAMAM¦FOUND», «BOZUK¦INVALID» };

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
bool «acik¦on» = false;
long «parlaklik¦brightness» = 100;  // %

void «uygula¦apply»() {
  int «guc¦power» = «acik¦on» ? «parlaklik¦brightness» * 255 / 100 : 0;
  analogWrite(LED_BUILTIN, «TERS¦INVERTED» ? 255 - «guc¦power» : «guc¦power»);
}

// «Düz bir JSON nesnesinde "ad": değer arar. Değer tam sayıdır; mantiksal ise yalnız true ya da false olabilir.¦Looks for "name": value in a flat JSON object. The value is a whole number or, with isBool, only true or false.»
«Sonuc¦Result» «alanOku¦readField»(const String &json, const char *«ad¦name», bool «mantiksal¦isBool», long &«deger¦value») {
  String «aranan¦wanted» = String('"') + «ad¦name» + '"';
  int i = json.indexOf(«aranan¦wanted»);
  if (i < 0) return «YOK¦MISSING»;
  const char *p = json.c_str() + i + «aranan¦wanted».length();
  while (isspace(*p)) p++;
  if (*p++ != ':') return «BOZUK¦INVALID»;
  while (isspace(*p)) p++;
  const char *«bas¦start» = p;
  if («mantiksal¦isBool») {
    «deger¦value» = strncmp(p, "true", 4) == 0;
    if («deger¦value») p += 4;
    else if (strncmp(p, "false", 5) == 0) p += 5;
  } else {
    char *«son¦end»;
    «deger¦value» = strtol(p, &«son¦end», 10);
    p = «son¦end»;
  }
  if (p == «bas¦start») return «BOZUK¦INVALID»;
  while (isspace(*p)) p++;
  return *p == ',' || *p == '}' ? «TAMAM¦FOUND» : «BOZUK¦INVALID»;  // «Yarım kalmış bir sayı da geçmez: 30.5 ya da 30x¦A number that goes on is refused as well: 30.5 or 30x»
}

void «hata¦sendError»(int «kod¦code», const char *«neden¦reason») {
  «sunucu¦server».send(«kod¦code», "application/json", String("{\"«hata¦error»\":\"") + «neden¦reason» + "\"}");
}

void «lambayiGonder¦sendLamp»() {
  char s[64];
  snprintf(s, sizeof(s), "{\"«acik¦on»\":%s,\"«parlaklik¦brightness»\":%ld}", «acik¦on» ? "true" : "false", «parlaklik¦brightness»);
  «sunucu¦server».send(200, "application/json", s);
}

void «lambayiDegistir¦changeLamp»() {
  String json = «sunucu¦server».arg("plain");  // «"plain": isteğin gövdesi¦"plain" is the body of the request»
  long a = «acik¦on», p = «parlaklik¦brightness»;
  «Sonuc¦Result» «sa¦ra» = «alanOku¦readField»(json, "«acik¦on»", true, a), «sp¦rb» = «alanOku¦readField»(json, "«parlaklik¦brightness»", false, p);
  if («sa¦ra» == «YOK¦MISSING» && «sp¦rb» == «YOK¦MISSING») return «hata¦sendError»(400, "«acik ya da parlaklik gerekli¦on or brightness needed»");
  if («sa¦ra» == «BOZUK¦INVALID») return «hata¦sendError»(400, "«acik: true ya da false¦on: true or false»");
  if («sp¦rb» == «BOZUK¦INVALID» || p < 0 || p > 100) return «hata¦sendError»(400, "«parlaklik: 0-100 arasi tam sayi¦brightness: whole number from 0 to 100»");
  // «Ancak her şey doğruysa değiştir: istek ya bütünüyle uygulanır ya hiç.¦Change things only when all of it is right: a request is applied fully or not at all.»
  «acik¦on» = a;
  «parlaklik¦brightness» = p;
  «uygula¦apply»();
  «lambayiGonder¦sendLamp»();
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  «uygula¦apply»();
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  «sunucu¦server».on("/api/«lamba¦lamp»", HTTP_GET, «lambayiGonder¦sendLamp»);
  «sunucu¦server».on("/api/«lamba¦lamp»", HTTP_POST, «lambayiDegistir¦changeLamp»);
  «sunucu¦server».onNotFound([]() { «hata¦sendError»(404, "«boyle bir adres yok¦no such address»"); });
  «sunucu¦server».begin();
  Serial.printf("\nhttp://%s/api/«lamba¦lamp»\n", WiFi.localIP().toString().c_str());
}

void loop() {
  «sunucu¦server».handleClient();
}
