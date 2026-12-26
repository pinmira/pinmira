name: MQTT
title: «MQTT: yayınla ve dinle¦MQTT: publish and subscribe»
cat: network
boards: esp8266,esp32
lib: PubSubClient
parts: «Ağındaki bir MQTT sunucusu (örneğin bir bilgisayarda ya da Raspberry Pi'de Mosquitto)¦An MQTT server in your network (for example Mosquitto on a computer or Raspberry Pi)»
wiring: «Kablo gerekmez¦No wires needed»
about: «Kart sinyal gücünü bir konuya yazar, başka bir konudan gelen “1” ve “0” ile LED'i açıp kapatır. Fişi çekilirse sunucu “kapalı” haberini kart adına kendisi yayar. Home Assistant kullanıyorsan ayar yazmana gerek kalmaz: kart lambasını ve ölçümünü kendisi tanıtır. Bağlantı şifresizdir: yalnız ev ağında kullan, internete açma.¦The board writes its signal strength to one topic and switches the LED on “1” and “0” from another. When its power is cut, the server spreads the news “offline” on its behalf. If you use Home Assistant, there is nothing to set up: the board introduces its lamp and its reading by itself. The connection is not encrypted: use it in your home network only, never across the internet.»
try: «Bilgisayarında kart/lamba konusuna 1 gönder. Sonra kartın fişini çek ve yaklaşık 20 saniye sonra kart/durum konusuna gelen haberi gör.¦Send 1 to the topic board/lamp from your computer. Then unplug the board and see the news on board/status about 20 seconds later.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif
#include <PubSubClient.h>
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Parolaları dosyayı paylaşmadan önce sil.¦Remove the passwords before you share the file.»
const char *«SUNUCU¦SERVER» = "192.168.1.10";
const char *«MQTT_KULLANICI¦MQTT_USER» = "«kullanici¦user»", *«MQTT_PAROLA¦MQTT_PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const char *«KONU_DURUM¦TOPIC_STATUS» = "«kart/durum¦board/status»", *«KONU_SINYAL¦TOPIC_SIGNAL» = "«kart/sinyal¦board/signal»", *«KONU_LAMBA¦TOPIC_LAMP» = "«kart/lamba¦board/lamp»";

WiFiClient «ag¦net»;
PubSubClient mqtt(«ag¦net»);

void «mesajGeldi¦received»(char *«konu¦topic», byte *«veri¦data», unsigned int n) {
  Serial.printf("%s: %.*s\n", «konu¦topic», (int)n, (const char *)«veri¦data»);  // «Veri sıfırla bitmez; boyu ayrıca verilir.¦The data has no closing zero; its length comes separately.»
  if (n != 1 || strcmp(«konu¦topic», «KONU_LAMBA¦TOPIC_LAMP») != 0) return;
#ifdef ESP8266
  digitalWrite(LED_BUILTIN, «veri¦data»[0] == '1' ? LOW : HIGH);  // «Bu kartlarda LED ters çalışır.¦The LED of these boards is inverted.»
#else
  digitalWrite(LED_BUILTIN, «veri¦data»[0] == '1' ? HIGH : LOW);
#endif
}

// «Home Assistant'ın dinlediği konuya, o nesneyi anlatan bir JSON bırakılır. Değerleri taşıyan konular yukarıdakilerin aynısıdır; başka programlar bu mesajı görmezden gelir.¦A JSON text that describes the thing is left on a topic that Home Assistant listens to. The values still travel on the topics above; other programs ignore this message.»
void «tanit¦introduce»(const char *«tur¦type», const char *«ad¦name», const char *«ayar¦settings») {
  String no = WiFi.macAddress();
  no.replace(":", "");
  String «konu¦topic» = String("homeassistant/") + «tur¦type» + "/" + no + "/config";
  String json = String("{\"name\":\"") + «ad¦name» + "\",\"unique_id\":\"" + no + "_" + «tur¦type» + "\"," + «ayar¦settings»
                + ",\"availability_topic\":\"" + «KONU_DURUM¦TOPIC_STATUS» + "\",\"payload_available\":\"«acik¦online»\",\"payload_not_available\":\"«kapali¦offline»\""
                + ",\"device\":{\"identifiers\":[\"" + no + "\"],\"name\":\"«Kart¦Board»\"}}";
  if (!mqtt.publish(«konu¦topic».c_str(), json.c_str(), true)) Serial.println("«tanitma mesaji sigmadi¦the introduction did not fit»");
}

void «baglan¦connect»() {
  static unsigned long «son¦last» = 0;
  if («son¦last» != 0 && millis() - «son¦last» < 5000) return;  // «Beş saniyede birden sık deneme.¦Try at most every five seconds.»
  «son¦last» = millis();
  // «Her kartın adı farklı olmalı; aynı adla bağlanan ikinci kart ilkini düşürür.¦Every board needs its own name; a second one with the same name throws the first one out.»
  String «kimlik¦id» = "«kart¦board»-" + WiFi.macAddress();
  // «Son vasiyet: bağlantı koparsa sunucu bu mesajı yayar. "true": yeni dinleyenler de son durumu görür.¦Last will: the server publishes this when the board is gone. "true": new listeners see the latest state too.»
  if (!mqtt.connect(«kimlik¦id».c_str(), «MQTT_KULLANICI¦MQTT_USER», «MQTT_PAROLA¦MQTT_PASSWORD», «KONU_DURUM¦TOPIC_STATUS», 0, true, "«kapali¦offline»")) {
    Serial.printf("«MQTT baglanamadi, kod¦MQTT connection failed, code» %d\n", mqtt.state());
    return;
  }
  Serial.println("«MQTT baglandi¦MQTT connected»");
  mqtt.publish(«KONU_DURUM¦TOPIC_STATUS», "«acik¦online»", true);
  mqtt.subscribe(«KONU_LAMBA¦TOPIC_LAMP»);  // «Her bağlantıda yeniden abone olunur.¦Subscribe again after every connection.»
  «tanit¦introduce»("light", "«Lamba¦Lamp»", (String("\"payload_on\":\"1\",\"payload_off\":\"0\",\"command_topic\":\"") + «KONU_LAMBA¦TOPIC_LAMP» + "\"").c_str());
  «tanit¦introduce»("sensor", "«Sinyal¦Signal»", (String("\"device_class\":\"signal_strength\",\"unit_of_measurement\":\"dBm\",\"state_topic\":\"") + «KONU_SINYAL¦TOPIC_SIGNAL» + "\"").c_str());
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  mqtt.setServer(«SUNUCU¦SERVER», 1883);
  mqtt.setCallback(«mesajGeldi¦received»);
  mqtt.setBufferSize(512);  // «Tanıtma mesajı kütüphanenin 256 baytlık kutusuna sığmaz.¦The introduction does not fit into the 256 bytes the library sets aside.»
  mqtt.setSocketTimeout(3);  // «Sunucu yoksa program en çok birkaç saniye takılır.¦Without a server the program is held up for a few seconds at most.»
}

void loop() {
  if (WiFi.status() != WL_CONNECTED) return;
  if (!mqtt.connected()) «baglan¦connect»();
  mqtt.loop();

  static unsigned long «son¦last» = 0;
  if (mqtt.connected() && millis() - «son¦last» >= 10000) {
    «son¦last» = millis();
    mqtt.publish(«KONU_SINYAL¦TOPIC_SIGNAL», String(WiFi.RSSI()).c_str());
  }
}
