name: «Olcum_Yolla_Sakla¦Send_And_Keep»
title: «Ölçümü bilgisayara yolla, ağ yoksa sakla (HTTP POST)¦Send readings to a computer, keep them while the network is down (HTTP POST)»
cat: network
boards: esp32, esp8266
parts: «Aynı ağda, üstünde Python olan bir bilgisayar; A0'a bir analog algılayıcı¦A computer with Python in the same network; an analog sensor for A0»
wiring: «Algılayıcının çıkışı → A0 (ESP32'de 36 ya da VP yazan pin; en çok 3,3 V)¦Output of the sensor → A0 (on an ESP32 the pin marked 36 or VP; 3.3 V at most)»
about: «Kart ölçümlerini kendi bilgisayarında çalışan küçük bir sunucuya yollar; üyelik ya da bulut gerekmez. Sunucu “200” demeden hiçbir ölçüm silinmez: ağ yarım saat gitse de sırayla sonradan gider. Kart saati bilmez, her ölçümün kaç saniye önce yapıldığını yazar; doğru zamanı bilgisayar hesaplar.¦The board sends its readings to a small server on your own computer; no account and no cloud. No reading is deleted before the server has said “200”: if the network is gone for half an hour, they all follow later in the right order. The board does not know the time, it says how many seconds ago each reading was taken; the computer works out the real time.»
try: «Bilgisayarda “python pc/sunucu.py” çalıştır (Windows güvenlik duvarı sorarsa özel ağ için izin ver), yazdığı adresi SUNUCU satırına koy. Sonra sunucuyu iki dakika kapat, yeniden aç ve olcumler.csv dosyasında boşluk ara.¦Run “python pc/server.py” on the computer (if the Windows firewall asks, allow private networks) and put the address it prints into the SERVER line. Then stop the server for two minutes, start it again and look for a gap in readings.csv.»
---
#ifdef ESP8266
#include <ESP8266HTTPClient.h>
#include <ESP8266WiFi.h>
#else
#include <HTTPClient.h>
#include <WiFi.h>
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const char *«SUNUCU¦SERVER» = "http://192.168.1.10:8000/«olcum¦reading»";
const unsigned long «OLCUM¦MEASURE_EVERY» = 10000, «GONDER¦SEND_EVERY» = 30000;  // ms

struct «Kayit¦Entry» {
  uint32_t «no¦number», «an¦at»;  // «sıra numarası, millis()¦running number, millis()»
  int «deger¦value»;
};
const int N = 200;  // «10 saniyede bir ölçümle yarım saatten fazla¦More than half an hour with one reading every 10 seconds»
«Kayit¦Entry» «kuyruk¦queue»[N];
int «bas¦head» = 0, «adet¦count» = 0;
uint32_t «no¦number» = 0;

void «olc¦measure»() {
  if («adet¦count» == N) {  // «Dolduysa en eskisi gider: yeni ölçüm daha değerlidir.¦When it is full, the oldest one goes: a new reading is worth more.»
    «bas¦head» = («bas¦head» + 1) % N;
    «adet¦count»--;
  }
  «kuyruk¦queue»[(«bas¦head» + «adet¦count»++) % N] = {«no¦number»++, (uint32_t)millis(), analogRead(A0)};
}

// «En eski 20 kaydı yollar; hepsi yerine ulaştıysa true.¦Sends the 20 oldest entries; true if all of them arrived.»
bool «gonder¦sendSome»() {
  int n = min(«adet¦count», 20);
  String «govde¦body»;
  «govde¦body».reserve(n * 24);
  for (int i = 0; i < n; i++) {
    const «Kayit¦Entry» &k = «kuyruk¦queue»[(«bas¦head» + i) % N];
    «govde¦body» += String(k.«no¦number») + ',' + String((millis() - k.«an¦at») / 1000) + ',' + String(k.«deger¦value») + '\n';
  }
  WiFiClient «istemci¦client»;
  HTTPClient http;
  http.setTimeout(3000);
  if (!http.begin(«istemci¦client», «SUNUCU¦SERVER»)) return false;
  http.addHeader("Content-Type", "text/csv");
  // «Kartın adresi ve bu açılışa özgü bir sayı: sunucu birkaç kartı ayırır, yeniden başlayan kartın 0'dan başlayan numaralarını da eskileriyle karıştırmaz.¦The address of the board and a number for this very start: the server can tell several boards apart, and does not mix up the numbers of a board that restarted from 0.»
  static const String «kimlik¦id» = WiFi.macAddress() + '/' + String(random(1000000000));
  http.addHeader("X-«Kart¦Board»", «kimlik¦id»);
  int «kod¦status» = http.POST(«govde¦body»);
  http.end();
  Serial.printf("%d «kayit¦entries» -> %d %s\n", n, «kod¦status», «kod¦status» < 0 ? http.errorToString(«kod¦status»).c_str() : "");
  if («kod¦status» != 200) return false;
  «bas¦head» = («bas¦head» + n) % N;
  «adet¦count» -= n;
  return true;
}

void setup() {
  Serial.begin(115200);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
}

void loop() {
  static unsigned long «sonOlcum¦lastMeasure» = -«OLCUM¦MEASURE_EVERY», «sonGonderim¦lastSend» = 0;
  if (millis() - «sonOlcum¦lastMeasure» >= «OLCUM¦MEASURE_EVERY») {  // «Ölçüm ağı beklemez.¦Measuring does not wait for the network.»
    «sonOlcum¦lastMeasure» += «OLCUM¦MEASURE_EVERY»;
    «olc¦measure»();
  }
  if (WiFi.status() != WL_CONNECTED || «adet¦count» == 0) return;
  // «Birikmiş kayıt çoksa beklemeden sıradakileri yolla.¦If many have piled up, send the next ones at once.»
  static bool «devam¦more» = false;
  if («devam¦more» || millis() - «sonGonderim¦lastSend» >= «GONDER¦SEND_EVERY») {
    «sonGonderim¦lastSend» = millis();
    «devam¦more» = «gonder¦sendSome»() && «adet¦count» >= 20;
  }
}
---«pc/sunucu.py¦pc/server.py»
"""«Ölçümleri alan küçük sunucu. Ek paket gerekmez.

Çalıştır: python pc/sunucu.py      Durdur: Ctrl+C
Ölçümler olcumler.csv dosyasına eklenir. Yalnız ev ağında kullan: parola sormaz.¦A small server that receives the readings. No extra package is needed.

Start: python pc/server.py      Stop: Ctrl+C
The readings are added to readings.csv. For your home network only: it asks for no password.»
"""
import csv
import datetime
import http.server
import socket

«DOSYA¦FILE» = "«olcumler¦readings».csv"
«gorulen¦seen» = {}


class «Alici¦Receiver»(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        """«Satır biçimi: sıra numarası, kaç saniye önce, değer. "200" cevabı kaybolursa kart aynı kayıtları yeniden yollar; onlar numarasından tanınır ve atlanır.¦One line is: running number, seconds ago, value. If the answer "200" gets lost, the board sends the same entries again; their numbers give them away and they are skipped.»"""
        «kart¦board» = self.headers.get("X-«Kart¦Board»", "?")
        «simdi¦now» = datetime.datetime.now()
        try:  # «Bu kapıya ağdaki herkes her şeyi yollayabilir.¦Anybody in the network can send anything to this port.»
            «boy¦size» = max(0, min(int(self.headers.get("Content-Length", 0)), 100000))
            «satirlar¦rows» = [tuple(map(int, s.split(","))) for s in self.rfile.read(«boy¦size»).decode("ascii").split()]
            «kayitlar¦entries» = [(no, «simdi¦now» - datetime.timedelta(seconds=«once¦ago»), «deger¦value») for no, «once¦ago», «deger¦value» in «satirlar¦rows»]
        except (ValueError, OverflowError):
            self.send_error(400)
            return
        «eski¦old» = «gorulen¦seen».setdefault(«kart¦board», set())
        with open(«DOSYA¦FILE», "a", newline="") as f:
            for no, «an¦at», «deger¦value» in «kayitlar¦entries»:
                if no not in «eski¦old»:
                    csv.writer(f).writerow([«an¦at».strftime("%Y-%m-%d %H:%M:%S"), «kart¦board».split("/")[0], «deger¦value»])
        «eski¦old».update(no for no, _, _ in «kayitlar¦entries»)
        self.send_response(200)
        self.end_headers()

    def log_message(self, «bicim¦form», *«degerler¦values»):
        print(datetime.datetime.now().strftime("%H:%M:%S"), getattr(self, "headers", {}).get("X-«Kart¦Board»", ""), «bicim¦form» % «degerler¦values»)


with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
    try:
        s.connect(("192.0.2.1", 9))
        «adres¦address» = s.getsockname()[0]
    except OSError:
        «adres¦address» = "«BU-BILGISAYARIN-ADRESI¦ADDRESS-OF-THIS-COMPUTER»"
print(f"«Kartta SUNUCU satırına yaz¦Put this into the SERVER line of the board»: http://{«adres¦address»}:8000/«olcum¦reading»")
try:
    http.server.ThreadingHTTPServer(("", 8000), «Alici¦Receiver»).serve_forever()
except KeyboardInterrupt:
    pass
