name: «Kablosuz_Monitor¦Wireless_Monitor»
title: «Kablosuz seri monitör ve sohbet odası (TCP)¦Wireless serial monitor and chat room (TCP)»
cat: network
boards: esp32, esp8266
about: «Tavandaki bir kartın yazdıklarını görmek için merdivene çıkman gerekmez: her satır hem USB'ye hem ağdan bağlananlara gider. Web sayfasından farkı, bağlantının açık kalması ve verinin anında akmasıdır. Aynı anda dört kişi bağlanabilir; birinin yazdığı satır komut değilse ötekilere iletilir.¦You need not climb a ladder to read what a board on the ceiling prints: every line goes to USB and to everybody connected over the network. Unlike a web page the connection stays open and the data flows at once. Four people can connect at the same time; a line that is not a command is passed on to the others.»
try: «PuTTY'de türü “Raw”, adresi monitörde yazan IP, kapıyı 23 seç (Linux ve Mac'te: nc adres 23). ac, kapat ve durum yaz. İkinci bir bilgisayardan da bağlan ve yazış. Parola ve şifreleme yoktur: yalnız ev ağında kullan.¦In PuTTY choose type “Raw”, the IP address from the monitor and port 23 (on Linux and Mac: nc address 23). Type on, off and status. Connect from a second computer as well and chat. There is no password and no encryption: use it in your home network only.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
const int «YANIK¦LIT» = LOW;  // «Bu kartlarda LED ters çalışır.¦The LED of these boards is inverted.»
#else
#include <WiFi.h>
#include <lwip/sockets.h>
const int «YANIK¦LIT» = HIGH;
#endif
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const int «EN_COK¦MOST» = 4;

WiFiServer «sunucu¦server»(23);
struct «Misafir¦Guest» {
  WiFiClient «hat¦line»;
  char «satir¦text»[64];
  byte n;
} «misafir¦guest»[«EN_COK¦MOST»];

// «Yavaş bir hattın tamponu doluysa satır ona yazılmaz; bütün kart onu beklemez. ESP32'de println() bir misafir için 10 saniye bekleyebilir, bu yüzden ağ katmanının beklemeyen işlevi kullanılır.¦If the buffer of a slow line is full, it misses this line; the board does not wait for it. On an ESP32 println() can wait 10 seconds for one guest, so the function of the network layer that never waits is used.»
void «yolla¦send_»(WiFiClient &c, const String &s) {
#ifdef ESP8266
  if (c.availableForWrite() > (int)s.length()) c.print(s);
#else
  send(c.fd(), s.c_str(), s.length(), MSG_DONTWAIT);
#endif
}

// «Herkese yaz.¦Write to everybody.»
void «yay¦broadcast»(const String &s, int «haric¦except» = -1) {
  Serial.println(s);
  for (int i = 0; i < «EN_COK¦MOST»; i++) {
    WiFiClient &c = «misafir¦guest»[i].«hat¦line»;
    if (i != «haric¦except» && c.connected()) «yolla¦send_»(c, s + "\r\n");
  }
}

void «isle¦handle»(int i) {
  «Misafir¦Guest» &m = «misafir¦guest»[i];
  if (strcmp(m.«satir¦text», "«ac¦on»") == 0 || strcmp(m.«satir¦text», "«kapat¦off»") == 0) {
    bool «ac¦on» = strcmp(m.«satir¦text», "«ac¦on»") == 0;
    digitalWrite(LED_BUILTIN, «ac¦on» ? «YANIK¦LIT» : !«YANIK¦LIT»);
    «yay¦broadcast»(«ac¦on» ? "* «lamba yandi¦the lamp is on»" : "* «lamba sondu¦the lamp is off»");
  } else if (strcmp(m.«satir¦text», "«durum¦status»") == 0) {
    m.«hat¦line».printf("* RSSI %d dBm, %lu s, «bos bellek¦free memory» %u\r\n", (int)WiFi.RSSI(), millis() / 1000, (unsigned)ESP.getFreeHeap());
  } else {
    «yay¦broadcast»(String("«misafir¦guest» ") + (i + 1) + ": " + m.«satir¦text», i);
  }
}

void «kabulEt¦welcome»() {
  WiFiClient «yeni¦fresh» = «sunucu¦server».accept();
  if (!«yeni¦fresh») return;
  for (int i = 0; i < «EN_COK¦MOST»; i++) {
    if («misafir¦guest»[i].«hat¦line».connected()) continue;
    «misafir¦guest»[i].«hat¦line» = «yeni¦fresh»;
    «misafir¦guest»[i].«hat¦line».setNoDelay(true);  // «Küçük satırlar beklemeden yola çıksın.¦Send small lines without waiting for more.»
    «misafir¦guest»[i].n = 0;
    «yay¦broadcast»(String("* «geldi: misafir¦joined: guest» ") + (i + 1));
    return;
  }
  «yeni¦fresh».println("«dolu, sonra dene¦full, try later»");
  «yeni¦fresh».stop();
}

void «dinle¦listen»(int i) {
  «Misafir¦Guest» &m = «misafir¦guest»[i];
  while (m.«hat¦line».available()) {
    char c = m.«hat¦line».read();
    if (c == '\n' && m.n > 0) {
      m.«satir¦text»[m.n] = 0;
      m.n = 0;
      «isle¦handle»(i);
    } else if ((byte)c >= 32 && (byte)c < 127 && m.n < sizeof(m.«satir¦text») - 1) {
      m.«satir¦text»[m.n++] = c;  // «Yalnız yazı: telnet programlarının açılışta yolladığı işaretler atlanır.¦Text only: the signs that telnet programs send at the start are skipped.»
    }
  }
}

void setup() {
  Serial.begin(115200);
  digitalWrite(LED_BUILTIN, !«YANIK¦LIT»);
  pinMode(LED_BUILTIN, OUTPUT);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  «sunucu¦server».begin();
  Serial.println();
  Serial.println(WiFi.localIP());
}

void loop() {
  «kabulEt¦welcome»();
  for (int i = 0; i < «EN_COK¦MOST»; i++) «dinle¦listen»(i);

  static unsigned long «son¦last» = 0;
  if (millis() - «son¦last» >= 5000) {
    «son¦last» += 5000;
    «yay¦broadcast»(String("A0: ") + analogRead(A0));  // «Seri monitöre yazacağın her şeyin yeri burası.¦This is the place for everything you would print to the monitor.»
  }
}
