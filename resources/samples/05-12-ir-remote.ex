name: «Kumanda_Tusu_Ogren¦Learn_a_Remote_Key»
title: «Kumandanın bir tuşunu öğret¦Teach it a key of your remote»
cat: sensors
boards: avr
lib: IRremote
parts: «38 kHz kızılötesi alıcı (VS1838B ya da TSOP38238), herhangi bir kumanda¦38 kHz infrared receiver (VS1838B or TSOP38238), any remote control»
wiring: «Kubbe sana bakarken: sol (OUT) → pin 7, orta (GND) → GND, sağ (VCC) → 5V. Başka bir alıcıda bacak sırasına bak.¦With the dome towards you: left (OUT) → pin 7, middle (GND) → GND, right (VCC) → 5V. With another receiver, check the order of the pins.»
about: «Her tuş bir adres ve bir komut numarası gönderir. Program ilk bastığın tuşu öğrenir ve sonra lambayı onunla açıp kapatır; numaraları önceden bilmen gerekmez.¦Every key sends an address and a command number. The program learns the first key you press and then switches the light with it, so you need not know the numbers in advance.»
try: «Tuşu basılı tut: kumanda “tekrar” işareti yollar ve lamba yanıp sönmez. IS_REPEAT satırını silip farkı gör.¦Hold the key down: the remote sends a “repeat” mark and the light does not flicker. Remove the IS_REPEAT line to see the difference.»
---
#include <IRremote.hpp>

uint16_t «adres¦address», «komut¦command»;
bool «ogrendi¦learned» = false;
unsigned long «sonYazi¦lastPrint» = 0;

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
  IrReceiver.begin(7);
}

void loop() {
  if (!«ogrendi¦learned» && millis() - «sonYazi¦lastPrint» >= 3000) {
    «sonYazi¦lastPrint» = millis();
    Serial.println("«Sinyal bekleniyor: kumandadan bir tusa bas¦Waiting for a signal: press a key of the remote»");
  }

  if (!IrReceiver.decode()) return;
  IRData d = IrReceiver.decodedIRData;
  IrReceiver.resume();  // «Hemen yeniden dinle; bu arada gelen kaçmasın.¦Listen again at once, so the next signal is not missed.»

  if (d.protocol == UNKNOWN) return;               // «Güneş, lamba ya da yarım kalmış bir sinyal¦Sunlight, a lamp or half a signal»
  if (d.flags & IRDATA_FLAGS_IS_REPEAT) return;    // «Tuş hâlâ basılı¦The key is still held down»

  Serial.print(getProtocolString(d.protocol));
  Serial.print(" «adres¦address» 0x");
  Serial.print(d.address, HEX);
  Serial.print(" «komut¦command» 0x");
  Serial.println(d.command, HEX);

  if (!«ogrendi¦learned») {
    «adres¦address» = d.address;
    «komut¦command» = d.command;
    «ogrendi¦learned» = true;
    Serial.println("«Bu tusu ogrendim¦I have learned this key»");
  } else if (d.address == «adres¦address» && d.command == «komut¦command») {
    digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
  }
}
