name: «R4_Matris_Grafik¦R4_Matrix_Graph»
title: «UNO R4 WiFi: Kartın LED matrisinde kayan grafik¦UNO R4 WiFi: Moving graph on the LED matrix of the board»
cat: families
boards: renesas_uno
parts: «Herhangi bir analog algılayıcı ya da 10 kΩ potansiyometre¦Any analog sensor, or a 10 kΩ potentiometer»
wiring: «Potansiyometrenin uçları 5V ve GND, ortası A1¦Ends of the potentiometer to 5V and GND, middle to A1»
about: «UNO R4 WiFi'nin üstünde 12 × 8 LED'lik bir ekran hazır gelir; ayrı bir ekrana ve kabloya gerek kalmaz. Program ölçümleri sütun sütun kaydırır ve ölçeği son 12 değere göre kendisi seçer, böylece küçük değişimler de görünür. Matrisi olmayan R4 kartlarında aynı grafik monitöre yazılır.¦The UNO R4 WiFi comes with a display of 12 × 8 LEDs, so no separate display and no wiring are needed. The program moves the readings along column by column and fits the scale to the last 12 values, so that small changes show as well. On R4 boards without a matrix the same graph goes to the monitor.»
try: «ARALIK değerini 60000 yap ve bir sıcaklık algılayıcısı bağla: matris son 12 dakikayı gösterir. EN_AZ_FARK değerini 1 yap ve gürültünün de grafik olduğunu gör.¦Set PERIOD to 60000 and connect a temperature sensor: the matrix shows the last 12 minutes. Set MIN_SPAN to 1 and see that noise makes a graph too.»
---
#ifdef ARDUINO_UNOR4_WIFI
#include "Arduino_LED_Matrix.h"
ArduinoLEDMatrix «matris¦matrix»;
#endif

const int «SUTUN¦COLS» = 12, «SATIR¦ROWS» = 8;
const unsigned long «ARALIK¦PERIOD» = 500;  // ms
const int «EN_AZ_FARK¦MIN_SPAN» = 40;       // «Ölçek bundan dar olmaz; yoksa gürültü dağ gibi görünür.¦The scale never gets narrower; otherwise noise looks like mountains.»
int «gecmis¦history»[«SUTUN¦COLS»];
int «dolu¦filled» = 0;

void «ekle¦add»(int v) {
  if («dolu¦filled» == «SUTUN¦COLS») {
    for (int i = 1; i < «SUTUN¦COLS»; i++) «gecmis¦history»[i - 1] = «gecmis¦history»[i];
    «dolu¦filled»--;
  }
  «gecmis¦history»[«dolu¦filled»++] = v;
}

void «goster¦show»(uint8_t (&«resim¦frame»)[«SATIR¦ROWS»][«SUTUN¦COLS»]) {
#ifdef ARDUINO_UNOR4_WIFI
  «matris¦matrix».renderBitmap(«resim¦frame», «SATIR¦ROWS», «SUTUN¦COLS»);
#else
  for (auto &«satir¦row» : «resim¦frame») {
    for (uint8_t p : «satir¦row») Serial.print(p ? '#' : '.');
    Serial.println();
  }
#endif
}

void «ciz¦draw»() {
  int «enAz¦lowest» = «gecmis¦history»[0], «enCok¦highest» = «gecmis¦history»[0];
  for (int i = 1; i < «dolu¦filled»; i++) {
    «enAz¦lowest» = min(«enAz¦lowest», «gecmis¦history»[i]);
    «enCok¦highest» = max(«enCok¦highest», «gecmis¦history»[i]);
  }
  int «genis¦span» = max(«enCok¦highest» - «enAz¦lowest», «EN_AZ_FARK¦MIN_SPAN»);

  uint8_t «resim¦frame»[«SATIR¦ROWS»][«SUTUN¦COLS»] = {};
  for (int i = 0; i < «dolu¦filled»; i++) {
    int h = («gecmis¦history»[i] - «enAz¦lowest») * («SATIR¦ROWS» - 1) / «genis¦span» + 1;  // «En alt satır hep yanar.¦The lowest row is always on.»
    for (int y = 0; y < h; y++) «resim¦frame»[«SATIR¦ROWS» - 1 - y][i] = 1;
  }
  «goster¦show»(«resim¦frame»);
  Serial.print("«son¦latest»:");
  Serial.print(«gecmis¦history»[«dolu¦filled» - 1]);
  Serial.print(" «alt¦bottom»:");
  Serial.print(«enAz¦lowest»);
  Serial.print(" «ust¦top»:");
  Serial.println(«enAz¦lowest» + «genis¦span»);
}

void setup() {
  Serial.begin(115200);
#ifdef ARDUINO_UNOR4_WIFI
  «matris¦matrix».begin();
#endif
}

void loop() {
  static unsigned long «an¦since» = millis();
  static unsigned long «toplam¦sum» = 0;
  static unsigned int n = 0;
  «toplam¦sum» += analogRead(A1);  // «Sütun, aradaki bütün ölçümlerin ortalamasıdır.¦A column is the mean of all readings in between.»
  n++;
  delay(1);
  if (millis() - «an¦since» < «ARALIK¦PERIOD») return;
  «an¦since» += «ARALIK¦PERIOD»;
  «ekle¦add»(«toplam¦sum» / n);
  «toplam¦sum» = n = 0;
  «ciz¦draw»();
}
