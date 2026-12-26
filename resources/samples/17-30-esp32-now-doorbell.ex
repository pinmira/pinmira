name: «ESP32_Kablosuz_Zil¦ESP32_NOW_Doorbell»
title: «ESP32: Modemsiz kablosuz zil (ESP-NOW)¦ESP32: Wireless doorbell without a router (ESP-NOW)»
cat: families
boards: esp32
parts: «İkinci bir ESP32 kart¦A second ESP32 board»
wiring: «Kablo gerekmez; iki kartı da USB'den ya da pilden besle¦No wires; power both boards from USB or a battery»
about: «ESP-NOW, ESP32 kartlarının WiFi radyosuyla doğrudan konuşmasıdır: ağ adı, şifre ve modem yoktur, bağlantı kurulmadığı için mesaj milisaniyeler içinde gider. Mesaj herkese yayınlanır; duyan her kart çalar ve “duydum” diye cevap verir, böylece gönderen zilin çaldığını bilir. Yayında şifreleme yoktur, yani kapı kilidi için uygun değildir.¦ESP-NOW lets ESP32 boards talk directly over their WiFi radio: no network name, no password and no router, and since there is no connection to set up, a message arrives within milliseconds. The message goes to everybody; every board that hears it rings and answers “heard”, so the sender knows that the bell went off. Broadcasts are not encrypted, so do not use this for a door lock.»
try: «Aynı programı iki karta yükle, birindeki BOOT düğmesine bas. Kartı uzaklaştır ve cevabın nerede kesildiğini bul. GRUP numarasını değiştirirsen iki ayrı zil birbirine karışmaz.¦Upload the same program to two boards and press BOOT on one of them. Carry it away and find out where the answer gets lost. With a different GROUP number two sets of bells do not mix.»
---
#include <ESP32_NOW.h>
#include <WiFi.h>

#ifndef LED_BUILTIN
#define LED_BUILTIN 2  // «Bu kartta LED pininin adı yok; LED başka pindeyse değiştir.¦This board has no name for the LED pin; change it if the LED is elsewhere.»
#endif

const uint8_t «GRUP¦GROUP» = 7, «KANAL¦CHANNEL» = 1;  // «Bütün kartlarda aynı¦The same on all boards»
enum «Tur¦Kind» : uint8_t { «ZIL¦RING», «DUYDUM¦HEARD» };
struct «Mesaj¦Message» {
  uint8_t «grup¦group»;
  «Tur¦Kind» «tur¦kind»;
  uint16_t «no¦number»;
};
volatile bool «cal¦ring» = false;
volatile uint16_t «calinacak¦toRing» = 0, «sonDuyulan¦confirmed» = 0;

const uint8_t «HEPSI¦ALL»[6] = {0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF};  // «Herkesin dinlediği adres¦The address that everybody listens to»
class «Herkes¦Everybody» : public ESP_NOW_Peer {
public:
  «Herkes¦Everybody»() : ESP_NOW_Peer(«HEPSI¦ALL», «KANAL¦CHANNEL», WIFI_IF_STA) {}
  bool «basla¦begin»() { return add(); }
  bool «gonder¦tell»(«Tur¦Kind» «tur¦kind», uint16_t «no¦number») {
    «Mesaj¦Message» m = {«GRUP¦GROUP», «tur¦kind», «no¦number»};
    return send((const uint8_t *)&m, sizeof(m)) == sizeof(m);
  }
} «herkes¦everybody»;

// «Tanımadığımız her karttan gelen mesaj buraya düşer. WiFi görevinde çalışır: kısa tut.¦Messages from every unknown board arrive here. It runs in the WiFi task, so keep it short.»
void «mesajGeldi¦onMessage»(const esp_now_recv_info_t *, const uint8_t *«veri¦data», int «boy¦length», void *) {
  «Mesaj¦Message» m;
  if («boy¦length» != sizeof(m)) return;
  memcpy(&m, «veri¦data», sizeof(m));
  if (m.«grup¦group» != «GRUP¦GROUP») return;
  if (m.«tur¦kind» == «ZIL¦RING») {
    «calinacak¦toRing» = m.«no¦number»;
    «cal¦ring» = true;
  } else {
    «sonDuyulan¦confirmed» = m.«no¦number»;
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(BOOT_PIN, INPUT_PULLUP);
  WiFi.mode(WIFI_STA);
  WiFi.setChannel(«KANAL¦CHANNEL»);
  while (!WiFi.STA.started()) delay(10);
  if (!ESP_NOW.begin() || !«herkes¦everybody».«basla¦begin»()) Serial.println("«ESP-NOW baslamadi¦ESP-NOW did not start»");
  ESP_NOW.onNewPeer(«mesajGeldi¦onMessage», nullptr);
  Serial.println("«hazir: BOOT dugmesi zili calar¦ready: the BOOT button rings the bell»");
}

void «zileBas¦pressBell»() {
  uint16_t «no¦number» = random(1, 65536);
  // «Yayının alındı bilgisi yoktur; cevap gelene kadar üç kez dene.¦A broadcast has no receipt; try three times until an answer comes.»
  for (int i = 0; i < 3; i++) {
    «herkes¦everybody».«gonder¦tell»(«ZIL¦RING», «no¦number»);
    for (uint32_t t = millis(); millis() - t < 100;) {
      if («sonDuyulan¦confirmed» == «no¦number») {
        Serial.printf("«duyuldu, %lu ms¦heard, %lu ms»\n", (unsigned long)(millis() - t + i * 100));
        return;
      }
      delay(1);
    }
  }
  Serial.println("«kimse duymadi¦nobody heard it»");
}

void loop() {
  static uint16_t «calan¦rung» = 0;
  if («cal¦ring») {
    «cal¦ring» = false;
    uint16_t «no¦number» = «calinacak¦toRing»;
    «herkes¦everybody».«gonder¦tell»(«DUYDUM¦HEARD», «no¦number»);
    if («no¦number» != «calan¦rung») {  // «Yinelenen mesaj zili ikinci kez çalmaz.¦A repeated message does not ring twice.»
      «calan¦rung» = «no¦number»;
      Serial.println("«ZIL!¦RING!»");
      for (int i = 0; i < 10; i++) {
        digitalWrite(LED_BUILTIN, i % 2 == 0);
        delay(100);
        if («cal¦ring») {  // «Karşı taraf yeniden soruyor: cevap yolda kaybolmuş.¦The other side asks again: the answer got lost.»
          «cal¦ring» = false;
          «herkes¦everybody».«gonder¦tell»(«DUYDUM¦HEARD», «calinacak¦toRing»);
        }
      }
    }
  }
  if (digitalRead(BOOT_PIN) == LOW) {
    «zileBas¦pressBell»();
    while (digitalRead(BOOT_PIN) == LOW) delay(10);
  }
  delay(5);
}
