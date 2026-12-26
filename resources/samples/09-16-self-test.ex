name: «Acilis_Testi¦Self_Test»
title: «Kart açılışta kendini sınasın¦Let the board check itself at start»
cat: design
boards: avr
parts: «Potansiyometre, düğme, LED, 220 Ω direnç¦Potentiometer, push button, LED, 220 Ω resistor»
wiring: «Potansiyometrenin uçları 5V ve GND, ortası A0. Pin 2 → düğme → GND. Pin 9 → direnç → LED → GND¦Potentiometer ends to 5V and GND, middle to A0. Pin 2 → button → GND. Pin 9 → resistor → LED → GND»
about: «Kopuk kablo ve takılı düğme en ucuz açılışta bulunur. Her sınama tabloda bir satırdır; zorunlu olanlardan biri başarısızsa asıl program hiç başlamaz.¦A broken wire or a stuck button is cheapest to find at start-up. Every check is one line of a table, and if one of the required ones fails, the real program does not start at all.»
try: «Düğmeyi basılı tutup kartı yeniden başlat; sonra A0 kablosunu çıkarıp dene. Gözle bakılması gereken tek şey, açılışta yarım saniye yanan LED'dir.¦Hold the button down and restart the board; then pull the wire out of A0 and try again. The only thing to check by eye is the LED, which lights for half a second at the start.»
---
#include <util/crc16.h>

const int «DUGME¦BUTTON» = 2, LED = 9;

// «Hesap yolu: bilinen metnin bilinen sonucu çıkmalı.¦The calculation: a known text must give its known result.»
bool «hesap¦calculation»() {
  const char *p = "123456789";
  uint16_t crc = 0xFFFF;
  while (*p) crc = _crc16_update(crc, *p++);
  return crc == 0x4B37;
}

// «Bellek: her bit hem 0 hem 1 olabilmeli.¦Memory: every bit must be able to be 0 and 1.»
bool «bellek¦memory»() {
  const byte «DESENLER¦PATTERNS»[] = {0x55, 0xAA};  // 01010101 / 10101010
  volatile byte «alan¦block»[256];
  for (byte «desen¦pattern» : «DESENLER¦PATTERNS») {
    for (int i = 0; i < 256; i++) «alan¦block»[i] = «desen¦pattern» ^ i;
    for (int i = 0; i < 256; i++)
      if («alan¦block»[i] != (byte)(«desen¦pattern» ^ i)) return false;
  }
  return true;
}

// «Boş duran bir düğme 1 okunur; açılışta 0 ise takılıdır ya da kablosu GND'ye değiyordur.¦An idle button reads 1; a 0 at start means it is stuck or its wire touches GND.»
bool «dugmeBirakilmis¦buttonReleased»() {
  return digitalRead(«DUGME¦BUTTON») == HIGH;
}

// «Boştaki giriş, iç dirençle 5 V'a çekilince tepeye çıkar; bağlı potansiyometre yerinde kalır.¦With the internal resistor on, an open input goes to the top; a connected potentiometer stays where it is.»
bool «algilayiciBagli¦sensorConnected»() {
  pinMode(A0, INPUT_PULLUP);
  delay(5);
  int «deger¦value» = analogRead(A0);
  pinMode(A0, INPUT);
  return «deger¦value» < 1000;
}

struct «Sinama¦Check» {
  const char *«ad¦name»;
  bool (*«sina¦run»)();
  bool «zorunlu¦required»;
};
const «Sinama¦Check» «SINAMALAR¦CHECKS»[] = {
  {"«hesap¦calculation»", «hesap¦calculation», true},
  {"«bellek¦memory»", «bellek¦memory», true},
  {"«algilayici¦sensor»", «algilayiciBagli¦sensorConnected», true},
  {"«dugme¦button»", «dugmeBirakilmis¦buttonReleased», false},
};

bool «kendiniSina¦selfTest»() {
  bool «baslayabilir¦mayStart» = true;
  for (const «Sinama¦Check» &s : «SINAMALAR¦CHECKS») {
    bool «gecti¦passed» = s.«sina¦run»();
    Serial.print(«gecti¦passed» ? "«TAMAM¦OK»    " : s.«zorunlu¦required» ? "«HATA ¦ERROR» " : "«UYARI¦WARN » ");
    Serial.println(s.«ad¦name»);
    if (!«gecti¦passed» && s.«zorunlu¦required») «baslayabilir¦mayStart» = false;
  }
  return «baslayabilir¦mayStart»;
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED, OUTPUT);
  digitalWrite(LED, HIGH);
  delay(500);
  digitalWrite(LED, LOW);
  if («kendiniSina¦selfTest»()) return;
  Serial.println("«Baslamadi. Sorunu gider ve karti yeniden baslat.¦Not started. Fix the problem and restart the board.»");
  while (true) {  // «Hızlı yanıp sönme: servis gerekli¦Fast blinking: needs service»
    digitalWrite(LED, millis() / 100 % 2);
  }
}

void loop() {
  analogWrite(LED, analogRead(A0) / 4);
}
