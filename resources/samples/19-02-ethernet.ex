name: «Kablolu_Ag_W5500¦Wired_Network_W5500»
title: «Kartı kabloyla ağa bağla (W5500)¦Connect the board to a network by cable (W5500)»
cat: network
boards: avr, megaavr, renesas_uno, samd, pico, stm32
lib: Ethernet
parts: «W5500 Ethernet modülü ya da shield'i, ağ kablosu, modemde boş bir yuva; A0'a bir algılayıcı¦W5500 Ethernet module or shield, network cable, a free socket on your router; a sensor on A0»
wiring: «Shield doğrudan takılır. Modülde: SCS → 10 (Blue Pill'de PA10), SCLK, MISO, MOSI → kartın SPI pinleri (Uno'da 13, 12, 11; Pico'da GP18, GP16, GP19; Blue Pill'de PA5, PA6, PA7), GND → GND. Besleme: 5V yazan ucu varsa oraya 5V. Yalnız 3.3V ucu olan modülü Uno'nun 3.3V pinine bağlama: çip 130 mA'yı aşabilir, o pin 50 mA verir; ayrı bir 3,3 V regülatör kullan.¦A shield is simply plugged on. Module: SCS → 10 (PA10 on a Blue Pill), SCLK, MISO, MOSI → the SPI pins of the board (13, 12, 11 on an Uno; GP18, GP16, GP19 on a Pico; PA5, PA6, PA7 on a Blue Pill), GND → GND. Power: 5V to the pin marked 5V if there is one. Do not run a module that has only a 3.3V pin from the 3.3V pin of an Uno: the chip can take 130 mA and that pin gives 50 mA; use a 3.3 V regulator of its own.»
about: «WiFi'si olmayan bir kart da ağa girer; kabloda parola yoktur, bağlantı metal kutunun içinde bile kopmaz. Kart adresini modemden ister (DHCP) ve ölçümünü bir web sayfasında gösterir. Kablo sonradan takılırsa yeniden başlatmadan bağlanır.¦A board without WiFi can join a network, too; a cable needs no password and works even inside a metal box. The board asks the router for an address (DHCP) and shows its reading on a web page. If the cable is plugged in later, it connects without a restart.»
try: «Monitörde yazan adresi telefonunun tarayıcısında aç. Sonra kabloyu çek, bir dakika bekle ve yeniden tak.¦Open the address from the monitor in the browser of your phone. Then pull out the cable, wait a minute and plug it in again.»
---
#include <Ethernet.h>
#include <SPI.h>

const int CS_PIN = 10;
// «Ağdaki her kartın numarası farklı olmalı. 02 ile başlayanlar kendi verdiğin numaralara ayrılmıştır.¦Every board in a network needs its own number. Those that start with 02 are set aside for numbers you make up.»
byte mac[] = {0x02, 0x00, 0x00, 0x12, 0x34, 0x56};
EthernetServer «sunucu¦server»(80);
bool «bagli¦connected» = false;

bool «baglan¦connect»() {
  Serial.println("«adres isteniyor...¦asking for an address...»");
  if (Ethernet.begin(mac, 8000) == 0) {  // «En çok 8 saniye bekler; belirtmezsen bir dakika.¦Waits 8 seconds at most; one minute if you do not say so.»
    Serial.println(Ethernet.hardwareStatus() == EthernetNoHardware ? "«modul bulunamadi: SPI kablolarina ve beslemeye bak¦no module found: check the SPI wires and the power»"
                   : Ethernet.linkStatus() == LinkOFF              ? "«ag kablosu takili degil¦the network cable is not plugged in»"
                                                                   : "«modem adres vermedi¦the router gave no address»");
    return false;
  }
  «sunucu¦server».begin();
  Serial.print("«tarayicida ac: http://¦open in a browser: http://»");
  Serial.println(Ethernet.localIP());
  return true;
}

// «İsteğin yalnız ilk satırı işe yarar: "GET /veri HTTP/1.1". Gerisi boş satıra kadar okunup atılır.¦Only the first line of the request matters: "GET /data HTTP/1.1". The rest is read and dropped up to the empty line.»
bool «istegiOku¦readRequest»(EthernetClient &c, char *«ilk¦first», size_t «boy¦size») {
  size_t n = 0;
  bool «ilkSatir¦firstLine» = true, «bos¦empty» = true;
  unsigned long «bas¦start» = millis();
  «ilk¦first»[0] = 0;
  while (c.connected() && millis() - «bas¦start» < 1000) {  // «Bağlanıp susan biri kartı kilitleyemesin.¦Nobody who connects and stays silent can block the board.»
    if (!c.available()) continue;
    char x = c.read();
    if (x == '\n') {
      if («bos¦empty») return true;
      «bos¦empty» = true;
      «ilkSatir¦firstLine» = false;
    } else if (x != '\r') {
      «bos¦empty» = false;
      if («ilkSatir¦firstLine» && n < «boy¦size» - 1) {
        «ilk¦first»[n++] = x;
        «ilk¦first»[n] = 0;
      }
    }
  }
  return false;
}

void «cevapla¦answer»(EthernetClient &c) {
  char «ilk¦first»[24];
  if (!«istegiOku¦readRequest»(c, «ilk¦first», sizeof(«ilk¦first»))) return;
  // «F(): metinler Flash'ta kalır, Uno'nun küçük RAM'ini doldurmaz.¦F() keeps the texts in Flash, so they do not fill the small RAM of an Uno.»
  if (strncmp(«ilk¦first», "GET /«veri¦data» ", 10) == 0) {
    c.print(F("HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n\r\n{\"a0\":"));
    c.print(analogRead(A0));
    c.print(F(",\"s\":"));
    c.print(millis() / 1000);
    c.println('}');
  } else if (strncmp(«ilk¦first», "GET / ", 6) == 0) {
    c.print(F("HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nConnection: close\r\n\r\n"
              "<!doctype html><meta name=viewport content='width=device-width'><title>«Kart¦Board»</title>"
              "<h1 id=a>...</h1><p>«Çalışma süresi¦Running for»: <span id=s></span> s"
              "<script>setInterval(()=>fetch('/«veri¦data»').then(r=>r.json()).then(d=>{a.textContent='A0: '+d.a0;s.textContent=d.s}),1000)</script>"));
  } else {
    c.print(F("HTTP/1.1 404 Not Found\r\nConnection: close\r\n\r\n"));
  }
}

void setup() {
  Serial.begin(115200);
  Ethernet.init(CS_PIN);
}

void loop() {
  static unsigned long «son¦last» = -10000UL;
  if (!«bagli¦connected») {
    if (millis() - «son¦last» < 10000) return;
    «bagli¦connected» = «baglan¦connect»();
    «son¦last» = millis();
    return;
  }
  if (Ethernet.linkStatus() == LinkOFF) {
    Serial.println("«kablo cekildi¦the cable was pulled out»");
    «bagli¦connected» = false;
    // «Çipin bağlantı yuvası azdır (Uno'da 4 tanesi kullanılır). Yarım kalanlar kapatılmazsa birkaç kesintiden sonra yer kalmaz ve kart ağa dönemez.¦The chip has few places for connections (4 are used on an Uno). Unless the ones left half open are closed, none is free after a few interruptions and the board cannot come back.»
    for (byte i = 0; i < MAX_SOCK_NUM; i++) EthernetClient(i).stop();
    return;
  }
  Ethernet.maintain();  // «Modemden alınan adres kiralıktır; süresi dolmadan uzatılır.¦The address is only on loan from the router; this renews it in time.»
  if (EthernetClient c = «sunucu¦server».available()) {
    «cevapla¦answer»(c);
    delay(2);  // «Son baytlar yola çıksın.¦Let the last bytes leave.»
    c.stop();
  }
}
