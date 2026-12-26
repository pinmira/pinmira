name: «Guvenli_HTTPS¦Secure_HTTPS»
title: «Sertifikayı denetleyen HTTPS¦HTTPS that checks the certificate»
cat: network
boards: esp8266,esp32
about: «HTTPS yalnız şifrelemez, karşındakinin gerçekten o sunucu olduğunu da kanıtlar; ama ancak sertifikayı denetlersen. setInsecure() bu denetimi kapatır ve araya giren birine kapıyı açar. Program, kök sertifikaya ve internetten alınan saate dayanır: süresi geçmiş bir sertifika saatsiz fark edilemez.¦HTTPS does not only encrypt, it also proves that the other side really is that server, but only if you check the certificate. setInsecure() switches the check off and opens the door to anybody in between. The program relies on a root certificate and on the time from the internet: without a clock, an expired certificate goes unnoticed.»
try: «Program önce geçerli, sonra süresi bilerek geçirilmiş bir sınama adresini dener; ikincisi reddedilmelidir. Kendi sunucun için onun kök sertifikasını kok.h dosyasına koy: her sunucu bu kökü kullanmaz.¦The program first tries a valid test address and then one whose certificate has expired on purpose; the second must be refused. For your own server put its root certificate into root.h: not every server uses this one.»
---
#ifdef ESP8266
#include <ESP8266HTTPClient.h>
#include <ESP8266WiFi.h>
#else
#include <HTTPClient.h>
#include <WiFi.h>
#endif
#include <WiFiClientSecure.h>
#include <time.h>
#include "«kok¦root».h"

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
// «Sertifika kurumu Let's Encrypt'in herkese açık sınama adresleri¦Public test addresses of the certificate authority Let's Encrypt»
const char *«GECERLI¦VALID» = "https://valid.x1.test-certs.letsencrypt.org/";
const char *«SURESI_GECMIS¦EXPIRED» = "https://expired.x1.test-certs.letsencrypt.org/";

#ifdef ESP8266
BearSSL::X509List «kok¦root»(«KOK_SERTIFIKA¦ROOT_CERTIFICATE»);
#endif

void «saatiAl¦getTime»() {
  configTime(0, 0, "pool.ntp.org", "time.nist.gov");
  Serial.print("«saat bekleniyor¦waiting for the time»");
  while (time(nullptr) < 1700000000) {  // «Saat gelene kadar 1970 yılındadır.¦Until the time arrives, the board lives in 1970.»
    delay(500);
    Serial.print('.');
  }
  Serial.println(" «tamam¦ok»");
}

void «dene¦tryAddress»(const char *«adres¦address») {
  Serial.println(«adres¦address»);
  WiFiClientSecure «istemci¦client»;
#ifdef ESP8266
  «istemci¦client».setTrustAnchors(&«kok¦root»);
#else
  «istemci¦client».setCACert(«KOK_SERTIFIKA¦ROOT_CERTIFICATE»);
#endif
  HTTPClient http;
  http.setTimeout(15000);  // «Anahtar hesabı küçük bir işlemcide birkaç saniye sürebilir.¦Working out the keys can take a small processor a few seconds.»
  if (!http.begin(«istemci¦client», «adres¦address»)) return;
  int «durum¦status» = http.GET();
  if («durum¦status» > 0) {
    Serial.printf("  «sunucu kanitlandi, HTTP¦server proven, HTTP» %d\n", «durum¦status»);
  } else {
    char «neden¦reason»[100] = "";
#ifdef ESP8266
    «istemci¦client».getLastSSLError(«neden¦reason», sizeof(«neden¦reason»));
#else
    «istemci¦client».lastError(«neden¦reason», sizeof(«neden¦reason»));
#endif
    Serial.printf("  «reddedildi¦refused»: %s %s\n", http.errorToString(«durum¦status»).c_str(), «neden¦reason»);
  }
  http.end();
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
  «saatiAl¦getTime»();
  «dene¦tryAddress»(«GECERLI¦VALID»);
  «dene¦tryAddress»(«SURESI_GECMIS¦EXPIRED»);
}

void loop() {}
--- «kok¦root».h
#pragma once
// «Kök sertifika ISRG Root X1, 4 Haziran 2035'e kadar geçerli. Kaynak: letsencrypt.org/certificates
// Kök gizli değildir; herkes görebilir. Süresi dolmadan yenisini koymayı unutma.¦Root certificate ISRG Root X1, valid until 4 June 2035. Source: letsencrypt.org/certificates
// A root is not a secret; anybody may see it. Remember to replace it before it expires.»
const char «KOK_SERTIFIKA¦ROOT_CERTIFICATE»[] =
    "-----BEGIN CERTIFICATE-----\n"
    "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\n"
    "-----END CERTIFICATE-----\n";
