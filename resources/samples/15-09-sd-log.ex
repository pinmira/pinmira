name: «SD_Kayit¦SD_Log»
title: «SD karta güvenli kayıt¦Safe logging to an SD card»
cat: bus
boards: avr
lib: SD
parts: «Seviye çeviricili SD kart modülü, FAT32 biçimli kart, düğme, LED, 220 Ω direnç¦SD card module with level shifter, card formatted as FAT32, push button, LED, 220 Ω resistor»
wiring: «Modül: CS → 10, SCK, MISO, MOSI (Uno'da 13, 12, 11), 5V, GND. Pin 2 → düğme → GND. Pin 8 → direnç → LED → GND¦Module: CS → 10, SCK, MISO, MOSI (13, 12, 11 on an Uno), 5V, GND. Pin 2 → button → GND. Pin 8 → resistor → LED → GND»
about: «Kayıt sırasında çıkarılan kart ya da kesilen elektrik dosyayı boş bırakabilir. Bu yüzden veri iki saniyede bir karta işlenir, düğme dosyayı kapatır ve LED sönünce kart güvenle çıkarılır.¦Pulling out the card or losing power while logging can leave the file empty. So the data is put on the card every two seconds, the button closes the file, and once the LED is off the card can be taken out safely.»
try: «flush() satırını sil, kayıt sürerken kartın fişini çek ve dosyanın kaç satır kaldığına bilgisayarda bak.¦Delete the flush() line, unplug the board while it is logging and see on a computer how many lines the file has.»
---
#include <SD.h>

const int CS_PIN = 10, «DUGME¦BUTTON» = 2, LED = 8;  // «Pin 13 SPI saati olduğu için kart üstündeki LED kullanılamaz.¦Pin 13 is the SPI clock, so the LED on the board cannot be used.»
File «dosya¦file»;
bool «kaydet¦logging» = true;

// «Her kayıt yeni dosyaya: LOG00.CSV, LOG01.CSV... Ad en çok 8 + 3 harf olabilir.¦A new file for every run: LOG00.CSV, LOG01.CSV... Names have at most 8 + 3 letters.»
bool «dosyaAc¦openFile»() {
  if (!SD.begin(CS_PIN)) {
    Serial.println("«kart yok ya da okunamiyor¦no card, or it cannot be read»");
    return false;
  }
  char «ad¦name»[] = "LOG00.CSV";
  for (byte i = 0; i < 100; i++) {
    «ad¦name»[3] = '0' + i / 10;
    «ad¦name»[4] = '0' + i % 10;
    if (SD.exists(«ad¦name»)) continue;
    «dosya¦file» = SD.open(«ad¦name», FILE_WRITE);
    if (!«dosya¦file») break;
    «dosya¦file».println("ms,A0");
    digitalWrite(LED, HIGH);
    Serial.print("«kaydediyor¦logging to»: ");
    Serial.println(«ad¦name»);
    return true;
  }
  Serial.println("«dosya acilamadi: kart dolu ya da kilitli olabilir¦cannot open a file: the card may be full or locked»");
  return false;
}

void «dosyaKapat¦closeFile»() {
  «dosya¦file».close();
  digitalWrite(LED, LOW);
}

bool «basildi¦pressed»() {
  static bool «onceki¦last» = false;
  static unsigned long «an¦since» = 0;
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («simdi¦now» == «onceki¦last» || millis() - «an¦since» < 30) return false;
  «onceki¦last» = «simdi¦now»;
  «an¦since» = millis();
  return «simdi¦now»;
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
}

void loop() {
  static unsigned long «sonSatir¦lastLine» = 0, «sonIsleme¦lastFlush» = 0, «sonDeneme¦lastTry» = -3000UL;
  if («basildi¦pressed»()) {
    «kaydet¦logging» = !«kaydet¦logging»;
    if (!«kaydet¦logging» && «dosya¦file») {
      «dosyaKapat¦closeFile»();
      Serial.println("«kapatildi, karti cikarabilirsin¦closed, you can take the card out»");
    }
  }
  if (!«kaydet¦logging») return;

  if (!«dosya¦file») {  // «Kart yoksa üç saniyede bir yeniden dene.¦Without a card, try again every three seconds.»
    if (millis() - «sonDeneme¦lastTry» < 3000) return;
    if (!«dosyaAc¦openFile»()) {
      «sonDeneme¦lastTry» = millis();
      return;
    }
  }
  if (millis() - «sonSatir¦lastLine» >= 100) {
    «sonSatir¦lastLine» = millis();
    «dosya¦file».print(«sonSatir¦lastLine»);
    «dosya¦file».print(',');
    «dosya¦file».println(analogRead(A0));
  }
  if (millis() - «sonIsleme¦lastFlush» >= 2000) {
    «sonIsleme¦lastFlush» = millis();
    «dosya¦file».flush();  // «Tampondaki veriyi ve dosyanın boyunu karta yazar.¦Puts the buffered data and the size of the file on the card.»
  }
  if («dosya¦file».getWriteError()) {
    Serial.println("«yazma hatasi: kart cikarilmis olabilir¦write error: the card may have been taken out»");
    «dosyaKapat¦closeFile»();
  }
}
