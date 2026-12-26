name: «Canli_Grafik_Sayfasi¦Live_Chart_Page»
title: «Kendini yenileyen grafik sayfası¦Web page with a live chart»
cat: network
boards: esp8266,esp32
parts: «Potansiyometre (isteğe bağlı)¦Potentiometer (optional)»
wiring: «Potansiyometrenin ortası → A0, uçları 3,3V ve GND. ESP32'de A0, GPIO36'dır; çıplak bir ESP8266 modülünün A0 pini 1 V'tan fazlasına dayanmaz.¦Middle of the potentiometer → A0, ends to 3.3V and GND. On an ESP32, A0 is GPIO36; on a bare ESP8266 module A0 does not stand more than 1 V.»
about: «Sayfa durmadan yeni değer sormaz: tarayıcı bir kez bağlanır ve bağlantı açık kalır, kart her ölçümü aynı hattan gönderir (sunucu olayları, SSE). Bağlantı koparsa tarayıcı kendiliğinden yeniden bağlanır. Giriş denetimi yoktur; yalnız ev ağında kullan.¦The page does not keep asking for new values: the browser connects once, the connection stays open and the board sends every reading through it (server-sent events, SSE). If it breaks, the browser connects again by itself. There is no login, so use it in your home network only.»
try: «Sayfayı telefonda ve bilgisayarda aynı anda aç. Sonra karta yeniden başlat düğmesiyle bas: grafik birkaç saniye sonra kaldığı yerden sürer.¦Open the page on a phone and a computer at the same time. Then press the reset button of the board: after a few seconds the chart goes on where it stopped.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
const int «EN_COK¦HIGHEST» = 1023;
#else
#include <WiFi.h>
const int «EN_COK¦HIGHEST» = 4095;
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»

// «Tarayıcıya giden sayfa. EventSource bağlantıyı açar, gelen her satır için onmessage çalışır.¦The page for the browser. EventSource opens the connection, and onmessage runs for every line that arrives.»
const char «SAYFA¦PAGE»[] PROGMEM = R"(<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width">
<body style="font:20px sans-serif;margin:1em"><h3>A0: <span id=v>-</span> %</h3>
<canvas id=c width=600 height=220 style="width:100%;border:1px solid #aaa"></canvas>
<script>
let d = [], c = document.getElementById('c'), g = c.getContext('2d'), v = document.getElementById('v');
new EventSource('/events').onmessage = e => {
  v.textContent = e.data;
  d.push(+e.data);
  if (d.length > 300) d.shift();
  g.clearRect(0, 0, 600, 220);
  g.beginPath();
  d.forEach((y, x) => g.lineTo(x * 2, 210 - y * 2));
  g.stroke();
};
</script>)";

WiFiServer «sunucu¦server»(80);
const int N = 4;
WiFiClient «izleyen¦viewer»[N];  // «Bağlantısı açık kalan tarayıcılar¦Browsers whose connection stays open»

void «istegiKarsila¦handleRequest»() {
  WiFiClient c = «sunucu¦server».accept();
  if (!c) return;
  c.setTimeout(300);
  String «istek¦request» = c.readStringUntil('\n');         // «"GET /events HTTP/1.1" gibi¦Such as "GET /events HTTP/1.1"»
  while (c.readStringUntil('\n').length() > 1) {}          // «Başlıkları boş satıra kadar atla.¦Skip the headers up to the empty line.»

  if («istek¦request».startsWith("GET /events ")) {
    c.print("HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-store\r\n\r\n");
    c.setNoDelay(true);  // «Küçük paketleri biriktirmeden yolla.¦Send small packets at once.»
    for (WiFiClient &«yer¦slot» : «izleyen¦viewer») {
      if («yer¦slot».connected()) continue;
      «yer¦slot» = c;
      return;  // «stop() yok: hat açık kalır.¦No stop(): the line stays open.»
    }
    // «Yer yok; tarayıcı birazdan yeniden dener.¦No place left; the browser will try again soon.»
  } else if («istek¦request».startsWith("GET / ")) {
    c.print("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nConnection: close\r\n\r\n");
    c.print(FPSTR(«SAYFA¦PAGE»));
  } else {
    c.print("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n");
  }
  c.stop();
}

void «yolla¦sendToAll»(float «deger¦value») {
  char s[32];
  snprintf(s, sizeof(s), "data: %.1f\n\n", «deger¦value»);  // «Bir olay "data:" ile başlar, boş satırla biter.¦An event starts with "data:" and ends with an empty line.»
  for (WiFiClient &c : «izleyen¦viewer»)
    if (c.connected()) c.print(s);
}

void setup() {
  Serial.begin(115200);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  «sunucu¦server».begin();
  Serial.printf("\nhttp://%s\n", WiFi.localIP().toString().c_str());
}

void loop() {
  static unsigned long «son¦last» = 0;
  «istegiKarsila¦handleRequest»();
  if (millis() - «son¦last» >= 100) {
    «son¦last» = millis();
    «yolla¦sendToAll»(analogRead(A0) * 100.0 / «EN_COK¦HIGHEST»);
  }
  delay(1);
}
