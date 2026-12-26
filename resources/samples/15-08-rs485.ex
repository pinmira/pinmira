name: «RS485_Adresli¦RS485_Addressed»
title: «RS485: uzun hatta adresle konuş¦RS485: talk by address on a long line»
cat: bus
boards: mega
parts: «2 Mega, 2 MAX485 modülü, bükümlü çift kablo¦2 Megas, 2 MAX485 modules, a twisted pair cable»
wiring: «Her kartta: TX1 (18) → DI, RX1 (19) → RO, pin 2 → DE ve RE (ikisi birlikte), 5V, GND. Modüller: A → A, B → B, GND → GND; hattın iki ucunda A ile B arasına 120 Ω. Yalnız soran kartta pin 3 → GND¦On each board: TX1 (18) → DI, RX1 (19) → RO, pin 2 → DE and RE (both together), 5V, GND. Modules: A → A, B → B, GND → GND; 120 Ω between A and B at both ends of the line. Only on the asking board: pin 3 → GND»
about: «Tek çift kabloyu herkes paylaşır, bu yüzden aynı anda yalnız biri konuşabilir. Bir kart sırayla adres söyler, yalnız adresi söylenen cevap verir. İşin püf noktası, son bit hattan çıkar çıkmaz vericiyi kapatmaktır.¦Everybody shares one pair of wires, so only one may talk at a time. One board calls the addresses in turn, and only the one that was called answers. The trick is to switch the transmitter off as soon as the last bit has left.»
try: «Üçüncü bir karta BEN = 2 ile yükle. Sonra flush() satırını sil: paketin sonu kesilir ve cevaplar kaybolur.¦Upload with ME = 2 to a third board. Then delete the flush() line: the end of the packet is cut off and the answers get lost.»
---
#include <util/crc16.h>

const byte «BEN¦ME» = 1;          // «Cevap veren kartın adresi: 1, 2...¦Address of an answering board: 1, 2...»
const byte «SON_ADRES¦LAST_ADDRESS» = 2;  // «Soran kart 1'den buraya kadar sorar.¦The asking board calls from 1 up to here.»
const int «YON¦DIRECTION» = 2, «SORAN_MI¦IS_ASKING» = 3;

struct «Paket¦Packet» {
  byte «kime¦to», «kimden¦from»;
  int «deger¦value»;
  byte crc;
} __attribute__((packed));

byte «denetim¦check»(const «Paket¦Packet» &p) {
  const byte *b = (const byte *)&p;
  byte c = 0xFF;
  for (size_t i = 0; i < sizeof(p) - 1; i++) c = _crc8_ccitt_update(c, b[i]);
  return c;
}

void «gonder¦send»(byte «kime¦to», byte «kimden¦from», int «deger¦value») {
  «Paket¦Packet» p = {«kime¦to», «kimden¦from», «deger¦value», 0};
  p.crc = «denetim¦check»(p);
  digitalWrite(«YON¦DIRECTION», HIGH);
  Serial1.write((const byte *)&p, sizeof(p));
  Serial1.flush();  // «Son bit çıkana kadar bekler.¦Waits until the last bit has left.»
  digitalWrite(«YON¦DIRECTION», LOW);  // «Hat artık başkasının.¦Now the line is free for others.»
}

bool «al¦receive»(«Paket¦Packet» &p) {
  static byte n = 0;
  static unsigned long «son¦last» = 0;
  if (n > 0 && millis() - «son¦last» > 5) n = 0;  // «Araya sessizlik girdiyse paket yarım kalmıştır; baştan başla.¦After a silence the packet was cut short; start over.»
  while (Serial1.available()) {
    ((byte *)&p)[n++] = Serial1.read();
    «son¦last» = millis();
    if (n == sizeof(p)) {
      n = 0;
      return p.crc == «denetim¦check»(p);
    }
  }
  return false;
}

void «sor¦ask»(byte «adres¦address») {
  static «Paket¦Packet» p;
  «gonder¦send»(«adres¦address», 0, 0);
  Serial.print(«adres¦address»);
  for (unsigned long «bas¦start» = millis(); millis() - «bas¦start» < 50;) {
    if (!«al¦receive»(p) || p.«kime¦to» != 0 || p.«kimden¦from» != «adres¦address») continue;
    Serial.print(": ");
    Serial.println(p.«deger¦value»);
    return;
  }
  Serial.println(": «cevap yok¦no answer»");
}

void «cevapla¦answer»() {
  static «Paket¦Packet» p;
  if (!«al¦receive»(p) || p.«kime¦to» != «BEN¦ME») return;
  delay(1);  // «Soran kart hattı bırakmış olsun.¦Gives the asking board time to let go of the line.»
  «gonder¦send»(0, «BEN¦ME», analogRead(A0));
}

void setup() {
  digitalWrite(«YON¦DIRECTION», LOW);
  pinMode(«YON¦DIRECTION», OUTPUT);
  pinMode(«SORAN_MI¦IS_ASKING», INPUT_PULLUP);
  Serial.begin(115200);
  Serial1.begin(9600);
  pinMode(19, INPUT_PULLUP);  // «Gönderirken RO boşta kalır; bu olmazsa alıcı çöp okur.¦RO floats while sending; without this the receiver reads garbage.»
}

void loop() {
  if (digitalRead(«SORAN_MI¦IS_ASKING») == HIGH) {
    «cevapla¦answer»();
    return;
  }
  for (byte a = 1; a <= «SON_ADRES¦LAST_ADDRESS»; a++) «sor¦ask»(a);
  delay(500);
}
