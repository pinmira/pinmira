name: «WiFi_Kurulum_Sayfasi¦WiFi_Setup_Page»
title: «WiFi'yi telefondan kur¦Set up WiFi from a phone»
cat: network
boards: esp8266,esp32
about: «Koda parola yazmak gerekmez: kart kayıtlı ağa bağlanamazsa kendi ağını açar ve telefonda bir kurulum sayfası gösterir. Seçilen ağ kartın belleğinde kalır. Kurulum ağının da parolası vardır, çünkü ev parolan o ağ üzerinden gider.¦No password in the code: if the board cannot join the stored network, it opens its own and shows a setup page on your phone. The chosen network stays in the memory of the board. The setup network has a password too, because your home password travels over it.»
try: «KURULUM_PAROLASI değerini değiştir, telefonla “Kart-Kurulum” ağına bağlan. Sayfa kendiliğinden açılmazsa 192.168.4.1 adresine git. Ağı değiştirmek için açılıştan sonraki üç saniye içinde BOOT (FLASH) düğmesine bas.¦Change SETUP_PASSWORD, then join the network “Board-Setup” with your phone. If the page does not open by itself, go to 192.168.4.1. To change the network later, press the BOOT (FLASH) button within three seconds after the start.»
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
#include <DNSServer.h>

const char *«KURULUM_AGI¦SETUP_NETWORK» = "«Kart-Kurulum¦Board-Setup»";
const char *«KURULUM_PAROLASI¦SETUP_PASSWORD» = "«beni-degistir¦change-me-now»";  // «En az 8 harf¦At least 8 letters»
const int «DUGME¦BUTTON» = 0;

DNSServer dns;
bool «kurulum¦setupMode» = false;
String «secenekler¦options»;

// «Ağ adını başkası seçer; içindeki işaretler sayfaya kod olarak karışmamalı.¦Somebody else chose the network name; its signs must not become code in the page.»
String «htmlYap¦escapeHtml»(const String &s) {
  String «cikis¦out»;
  for (char c : s) {
    if (c == '&') «cikis¦out» += F("&amp;");
    else if (c == '<') «cikis¦out» += F("&lt;");
    else if (c == '"') «cikis¦out» += F("&quot;");
    else «cikis¦out» += c;
  }
  return «cikis¦out»;
}

bool «baglantiBekle¦waitForWifi»() {
  for (int i = 0; i < 30 && WiFi.status() != WL_CONNECTED; i++) delay(500);
  return WiFi.status() == WL_CONNECTED;
}

void «sayfa¦page»() {
  String h = F("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'>"
               "<body style='font:20px sans-serif;max-width:20em;margin:2em auto'><h3>«WiFi kurulumu¦WiFi setup»</h3><form method=post action=/save>"
               "<p>«Ag¦Network»<br><input name=ssid list=l maxlength=32 required><datalist id=l>");
  h += «secenekler¦options»;
  h += F("</datalist><p>«Parola¦Password»<br><input name=pass type=password maxlength=63><p><button>«Baglan¦Connect»</button></form>");
  «sunucu¦server».send(200, "text/html", h);
}

void «kaydet¦save»() {
  String «ad¦name» = «sunucu¦server».arg("ssid"), «parola¦password» = «sunucu¦server».arg("pass");
  if («ad¦name».length() == 0 || «ad¦name».length() > 32 || («parola¦password».length() > 0 && «parola¦password».length() < 8)) {
    «sunucu¦server».send(400, "text/plain", "«Ag adi bos ya da parola 8 harften kisa.¦Network name is empty or the password has fewer than 8 letters.»");
    return;
  }
  «sunucu¦server».send(200, "text/plain", "«Deneniyor. Kurulum agi kaybolursa baglanti tamamdir.¦Trying. If the setup network disappears, it worked.»");
  delay(500);
  WiFi.begin(«ad¦name».c_str(), «parola¦password».c_str());  // «Ağ bilgisi kalıcı belleğe de yazılır.¦This also stores the network permanently.»
  if («baglantiBekle¦waitForWifi»()) ESP.restart();
  Serial.println("«baglanamadi, kurulum acik kaliyor¦could not connect, setup stays open»");
  WiFi.disconnect(false, false);
}

void «kurulumAc¦startSetup»() {
  WiFi.disconnect(false, false);  // «Son "false" önemli: saklanan ağ silinmesin.¦The last "false" matters: keep the stored network.»
  int n = WiFi.scanNetworks();
  for (int i = 0; i < n && i < 15; i++) «secenekler¦options» += "<option value=\"" + «htmlYap¦escapeHtml»(WiFi.SSID(i)) + "\">";
  WiFi.scanDelete();
  WiFi.mode(WIFI_AP_STA);
  WiFi.softAP(«KURULUM_AGI¦SETUP_NETWORK», «KURULUM_PAROLASI¦SETUP_PASSWORD»);
  // «Her ad kartın adresini verir; telefon bu yüzden sayfayı kendiliğinden açar.¦Every name leads to the board, which makes the phone open the page by itself.»
  dns.start(53, "*", WiFi.softAPIP());
  «sunucu¦server».on("/", HTTP_GET, «sayfa¦page»);
  «sunucu¦server».on("/save", HTTP_POST, «kaydet¦save»);
  «sunucu¦server».onNotFound([]() {
    «sunucu¦server».sendHeader("Location", "http://" + WiFi.softAPIP().toString() + "/");
    «sunucu¦server».send(302);
  });
  «sunucu¦server».begin();
  «kurulum¦setupMode» = true;
  Serial.printf("«kurulum agi¦setup network»: %s, http://%s\n", «KURULUM_AGI¦SETUP_NETWORK», WiFi.softAPIP().toString().c_str());
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.println("«Agi degistirmek icin simdi BOOT dugmesine bas¦Press BOOT now to change the network»");
  bool «istendi¦wanted» = false;
  for (int i = 0; i < 300 && !«istendi¦wanted»; i++) {
    «istendi¦wanted» = digitalRead(«DUGME¦BUTTON») == LOW;
    delay(10);
  }
  WiFi.persistent(true);
  WiFi.mode(WIFI_STA);
  if (!«istendi¦wanted») {
    WiFi.begin();  // «Adsız çağrı: en son saklanan ağ¦Without a name: the network stored last»
    if («baglantiBekle¦waitForWifi»()) {
      Serial.printf("«baglandi¦connected»: %s\n", WiFi.localIP().toString().c_str());
      return;
    }
  }
  «kurulumAc¦startSetup»();
}

void loop() {
  if («kurulum¦setupMode») {
    dns.processNextRequest();
    «sunucu¦server».handleClient();
    // «Elektrik kesintisinden sonra modem karttan geç açılabilir. Kimse kurulum yapmıyorsa beş dakika sonra kayıtlı ağı yeniden dene.¦After a power cut the router may start later than the board. If nobody is using the setup, try the stored network again after five minutes.»
    if (millis() > 300000 && WiFi.softAPgetStationNum() == 0) ESP.restart();
    return;
  }
  // «Asıl programın buraya gelir.¦Your own program goes here.»
}
