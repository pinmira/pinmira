name: «CAN_Olcum_Hatti¦CAN_Reading_Line»
title: «Uno'ya CAN ekle: ölçüm yayınla, hattın sağlığını izle (MCP2515)¦Add CAN to an Uno: publish readings and watch the health of the line (MCP2515)»
cat: bus
boards: avr, megaavr
lib: autowp-mcp2515
parts: «Her kart için: MCP2515 + TJA1050'li CAN modülü (kristalinin üstünde 8.000 yazar); hattın iki ucuna 120 Ω (çoğu modülde köprüyle takılır)¦For each board: CAN module with MCP2515 + TJA1050 (its crystal is marked 8.000); 120 Ω at both ends of the line (a jumper on most modules)»
wiring: «CS → 10, SCK, SI, SO → kartın SPI pinleri (Uno'da 13, 11, 12), VCC → 5V, GND → GND, INT boşta. İki modülün CANH uçları birbirine, CANL uçları birbirine, iki kartın GND'si de birleşik.¦CS → 10, SCK, SI, SO → the SPI pins of the board (13, 11, 12 on an Uno), VCC → 5V, GND → GND, INT open. CANH to CANH and CANL to CANL between the two modules, and connect GND of both boards.»
about: «Uno'nun çipinde CAN yoktur; bu modül paketleme, onay, yeniden gönderme ve hata saymayı üstlenir. Süzgeç de çipin içindedir: işine yaramayan mesajlar programa hiç uğramaz. Hata sayacı hattın nabzıdır: 0 sağlam, 128 “kimse beni duymuyor” demektir.¦The chip of an Uno has no CAN; this module takes care of framing, acknowledging, repeating and counting errors. Even the filter is inside the chip: messages you do not need never reach the program. The error counter is the pulse of the line: 0 is healthy, 128 means “nobody hears me”.»
try: «Tek modülün varsa DENEME değerini true yap: çip kendi yolladığını kendisi duyar. İki kartla çalışırken CANH telini çek, sayacın 128'e çıkışını ve tel takılınca geri inişini izle.¦With only one module, set TEST to true: the chip hears what it sends itself. With two boards, pull out the CANH wire, watch the counter climb to 128 and come down again once the wire is back.»
---
#include <SPI.h>
#include <mcp2515.h>

const byte «BEN¦ME» = 1;             // «Her kartta farklı: 1 ile 15 arası¦Different on every board: 1 to 15»
const bool «DENEME¦TEST» = false;     // «true: hat ve ikinci kart gerekmez¦true: needs no line and no second board»
const canid_t «OLCUM¦READING» = 0x100;  // «0x100 + kart numarası. Küçük numara hatta öncelik demektir.¦0x100 + board number. A lower number has priority on the line.»

MCP2515 can(10);

bool «baslat¦startCan»() {
  if (can.reset() != MCP2515::ERROR_OK) return false;
  if (can.setBitrate(CAN_125KBPS, MCP_8MHZ) != MCP2515::ERROR_OK) return false;  // «Hız ve kristal: ikisi de doğru olmazsa hiçbir şey duyulmaz.¦Speed and crystal: unless both are right, nothing is heard at all.»
  // «Maske 1 olan bitlere bakılır: 0x7F0 ile yalnız 0x100 ... 0x10F geçer.¦Only bits with a 1 in the mask are compared: 0x7F0 lets just 0x100 ... 0x10F pass.»
  can.setFilterMask(MCP2515::MASK0, false, 0x7F0);
  can.setFilterMask(MCP2515::MASK1, false, 0x7F0);
  for (byte i = 0; i < 6; i++) can.setFilter((MCP2515::RXF)i, false, «OLCUM¦READING»);
  return («DENEME¦TEST» ? can.setLoopbackMode() : can.setNormalMode()) == MCP2515::ERROR_OK;
}

void «yayinla¦publish»() {
  static byte «sira¦number» = 0;
  int «deger¦value» = analogRead(A0);
  can_frame m = {};
  m.can_id = «OLCUM¦READING» + «BEN¦ME»;
  m.can_dlc = 3;
  m.data[0] = «sira¦number»++;  // «Alan, atlanan numaradan kayıp mesajı anlar.¦A gap in the numbers tells the receiver that a message was lost.»
  m.data[1] = highByte(«deger¦value»);
  m.data[2] = lowByte(«deger¦value»);
  if (can.sendMessage(&m) != MCP2515::ERROR_OK) Serial.println("«kuyruk dolu: kimse onaylamiyor¦queue full: nobody acknowledges»");
}

void «al¦receive»(const can_frame &m) {
  static byte «beklenen¦expected»[16];
  static bool «tanidik¦known»[16];
  byte «kim¦who» = m.can_id & 0x0F;
  if (m.can_dlc != 3) return;
  byte «kayip¦lost» = «tanidik¦known»[«kim¦who»] ? m.data[0] - «beklenen¦expected»[«kim¦who»] : 0;
  «tanidik¦known»[«kim¦who»] = true;
  «beklenen¦expected»[«kim¦who»] = m.data[0] + 1;
  Serial.print("«kart¦board» ");
  Serial.print(«kim¦who»);
  Serial.print(": ");
  Serial.print(m.data[1] << 8 | m.data[2]);
  if («kayip¦lost») {
    Serial.print("  «kayip mesaj¦messages lost»: ");
    Serial.print(«kayip¦lost»);
  }
  Serial.println();
}

void setup() {
  Serial.begin(115200);
  while (!«baslat¦startCan»()) {
    Serial.println("«MCP2515 cevap vermiyor: SPI kablolarina ve beslemeye bak¦no answer from the MCP2515: check the SPI wires and the power»");
    delay(2000);
  }
}

void loop() {
  static unsigned long «sonYayin¦lastSend» = 0, «sonDurum¦lastStatus» = 0;
  can_frame m;
  while (can.readMessage(&m) == MCP2515::ERROR_OK) «al¦receive»(m);

  if (millis() - «sonYayin¦lastSend» >= 500) {
    «sonYayin¦lastSend» = millis();
    «yayinla¦publish»();
  }
  if (millis() - «sonDurum¦lastStatus» >= 3000) {
    «sonDurum¦lastStatus» = millis();
    byte «gonderme¦sending» = can.errorCountTX();
    Serial.print("«hata sayaci: gonderme¦error counters: sending» ");
    Serial.print(«gonderme¦sending»);
    Serial.print(", «alma¦receiving» ");
    Serial.print(can.errorCountRX());
    Serial.println(«gonderme¦sending» >= 128 ? "  «beni kimse duymuyor: teller, hiz, 120 ohm?¦nobody hears me: wires, speed, 120 ohm?»" : "");
  }
}
