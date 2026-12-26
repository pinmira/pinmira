name: «Hava_Durumu_JSON¦Weather_JSON»
title: «İnternetten hava durumu (HTTP ve JSON)¦Weather from the internet (HTTP and JSON)»
cat: network
boards: esp8266,esp32
lib: ArduinoJson
about: «Kart bir web adresini açar, gelen JSON metnini ArduinoJson ile çözer ve içinden üç sayı alır. Kod önce HTTP durumuna, sonra JSON'un sağlamlığına bakar; hatalı cevap yanlış sıcaklık olarak görünmez.¦The board opens a web address, reads the JSON text with ArduinoJson and takes three numbers out of it. It checks the HTTP status first and then the JSON, so a bad answer never shows up as a wrong temperature.»
try: «Enlem ve boylamı kendi şehrinle değiştir. Bağlantı şifresizdir: herkese açık hava verisi için yeter, parola ya da anahtar gönderilecek yerde HTTPS kullan.¦Put in the latitude and longitude of your own town. The connection is not encrypted: fine for public weather data, but use HTTPS wherever a password or key is sent.»
---
#ifdef ESP8266
#include <ESP8266HTTPClient.h>
#include <ESP8266WiFi.h>
#else
#include <HTTPClient.h>
#include <WiFi.h>
#endif
#include <ArduinoJson.h>

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
// «Ankara. Open-Meteo üyelik ve anahtar istemez.¦London. Open-Meteo needs no account and no key.»
const char *«ADRES¦ADDRESS» = "http://api.open-meteo.com/v1/forecast?latitude=«39.93&longitude=32.86¦51.51&longitude=-0.13»"
                    "&current=temperature_2m,relative_humidity_2m,wind_speed_10m";

bool «havayiAl¦getWeather»() {
  WiFiClient «istemci¦client»;
  HTTPClient http;
  http.setTimeout(8000);
  if (!http.begin(«istemci¦client», «ADRES¦ADDRESS»)) return false;
  int «kod¦status» = http.GET();
  if («kod¦status» != HTTP_CODE_OK) {  // «Eksi sayı: sunucuya hiç ulaşılamadı.¦A negative number: the server was not reached at all.»
    Serial.printf("HTTP %d %s\n", «kod¦status», «kod¦status» < 0 ? http.errorToString(«kod¦status»).c_str() : "");
    http.end();
    return false;
  }
  JsonDocument «belge¦doc»;
  DeserializationError «hata¦error» = deserializeJson(«belge¦doc», http.getString());
  http.end();
  if («hata¦error») {
    Serial.printf("JSON: %s\n", «hata¦error».c_str());
    return false;
  }
  JsonObject «an¦current» = «belge¦doc»["current"];
  if (!«an¦current»["temperature_2m"].is<float>()) {  // «Alan yoksa 0 °C sanılmasın.¦A missing field must not be taken for 0 °C.»
    Serial.println("«cevapta sicaklik yok¦no temperature in the answer»");
    return false;
  }
  Serial.printf("%s  %.1f C  «%%%d¦%d%%»  %.1f km/h\n", «an¦current»["time"].as<const char *>(), «an¦current»["temperature_2m"].as<float>(),
                «an¦current»["relative_humidity_2m"].as<int>(), «an¦current»["wind_speed_10m"].as<float>());
  return true;
}

void setup() {
  Serial.begin(115200);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  Serial.println();
}

void loop() {
  // «Veri 15 dakikada bir yenilenir; daha sık sormak ücretsiz sunucuyu boşuna yorar.¦The data changes every 15 minutes; asking more often only burdens a free server.»
  bool «oldu¦ok» = WiFi.status() == WL_CONNECTED && «havayiAl¦getWeather»();
  delay(«oldu¦ok» ? 15 * 60 * 1000UL : 60 * 1000UL);
}
