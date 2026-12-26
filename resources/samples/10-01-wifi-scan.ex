name: «WiFi_Tarama¦WiFi_Scan»
title: «Çevredeki WiFi ağları¦WiFi networks nearby»
cat: network
boards: esp8266,esp32
about: «Ağların adını, sinyal gücünü ve kanalını yazar. Bağlantı sorununda ilk bakılacak yerdir; -70 dBm'den zayıf ağlar güvenilir değildir.¦Prints name, signal strength and channel. The first thing to check when a connection fails; networks weaker than -70 dBm are not reliable.»
try: «Kartı başka bir odaya götür ve sinyalin nasıl değiştiğini izle.¦Carry the board to another room and watch the signal change.»
---
#ifdef ESP8266
#include <ESP8266WiFi.h>
#else
#include <WiFi.h>
#endif

void setup() {
  Serial.begin(115200);
  WiFi.mode(WIFI_STA);
  WiFi.disconnect();
}

void loop() {
  int n = WiFi.scanNetworks();
  Serial.printf("«%d ag bulundu¦%d networks found»\n", n);
  for (int i = 0; i < n; i++)
    Serial.printf("%4d dBm  «kanal¦channel» %2d  %s\n", (int)WiFi.RSSI(i), (int)WiFi.channel(i), WiFi.SSID(i).c_str());
  WiFi.scanDelete();
  delay(5000);
}
