name: «UDP_Iki_Kart¦UDP_Two_Boards»
title: «İki kart doğrudan konuşsun (UDP)¦Two boards talk directly (UDP)»
cat: network
boards: esp8266,esp32
about: «Bir karttaki düğme öbür karttaki LED'i açıp kapatır; arada sunucu yoktur ve adres yazmak gerekmez. UDP paketin vardığını garanti etmez, bu yüzden her mesaj üç kez gider ve numarası sayesinde yalnız bir kez işlenir.¦The button on one board switches the LED on the other, without a server and without typing addresses. UDP does not promise delivery, so every message is sent three times, and thanks to its number it is acted on only once.»
try: «Aynı programı iki karta yükle ve BOOT (FLASH) düğmesine bas. Mesajlar şifresizdir ve ağdaki herkes gönderebilir: kapı kilidi gibi işlerde kullanma.¦Upload the same program to two boards and press the BOOT (FLASH) button. The messages are not encrypted and anybody in the network can send them: do not use this for a door lock.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif
#include <WiFiUdp.h>
#ifndef LED_BUILTIN
#define LED_BUILTIN 2
#endif

const char *«AG¦NETWORK» = "«ag-adi¦network-name»";
const char *«PAROLA¦PASSWORD» = "«parola¦password»";  // «Dosyayı paylaşmadan önce sil.¦Remove it before you share the file.»
const unsigned int PORT = 4210;
const int «DUGME¦BUTTON» = 0;  // «Kart üstündeki BOOT / FLASH düğmesi¦The BOOT / FLASH button on the board»
WiFiUDP udp;

void «gonder¦send»(unsigned long «no¦number», bool «acik¦on») {
  for (int i = 0; i < 3; i++) {
    udp.beginPacket(WiFi.broadcastIP(), PORT);  // «Yayın adresi: ağdaki herkese¦The broadcast address: to everybody in the network»
    udp.printf("«LAMBA¦LAMP» %lu %d", «no¦number», «acik¦on»);
    udp.endPacket();
    delay(15);
  }
}

void «dinle¦listen»() {
  static IPAddress «sonKart¦lastBoard»;
  static unsigned long «sonNo¦lastNumber» = 0;
  if (udp.parsePacket() <= 0) return;
  char s[40];
  int n = udp.read(s, sizeof(s) - 1);
  s[n > 0 ? n : 0] = 0;
  unsigned long «no¦number»;
  int «acik¦on»;
  if (sscanf(s, "«LAMBA¦LAMP» %lu %d", &«no¦number», &«acik¦on») != 2) return;  // «Ağda başka programlar da konuşur.¦Other programs talk in the network too.»
  if (udp.remoteIP() == «sonKart¦lastBoard» && «no¦number» == «sonNo¦lastNumber») return;  // «Aynı mesajın kopyası¦A copy of the same message»
  «sonKart¦lastBoard» = udp.remoteIP();
  «sonNo¦lastNumber» = «no¦number»;
#ifdef ESP8266
  digitalWrite(LED_BUILTIN, «acik¦on» ? LOW : HIGH);  // «Bu kartlarda LED ters çalışır.¦The LED of these boards is inverted.»
#else
  digitalWrite(LED_BUILTIN, «acik¦on» ? HIGH : LOW);
#endif
  Serial.printf("%s: %s\n", udp.remoteIP().toString().c_str(), s);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  WiFi.mode(WIFI_STA);
  WiFi.begin(«AG¦NETWORK», «PAROLA¦PASSWORD»);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print('.');
  }
  Serial.printf("\n%s, port %u\n", WiFi.localIP().toString().c_str(), PORT);
  udp.begin(PORT);
}

void loop() {
  static bool «onceki¦last» = false, «acik¦on» = false;
  static unsigned long «no¦number» = random(1, 1000000);  // «Yeniden başlayan kart eski numaraları tekrarlamasın.¦So that a restarted board does not repeat old numbers.»
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«onceki¦last») {
    «acik¦on» = !«acik¦on»;
    «gonder¦send»(++«no¦number», «acik¦on»);
  }
  «onceki¦last» = «basili¦pressed»;
  «dinle¦listen»();
  delay(5);
}
