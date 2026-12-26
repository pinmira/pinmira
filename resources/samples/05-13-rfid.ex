name: «Kartla_Acilan_Kapi¦Card_Door»
title: «Kartla açılan kapı (RFID)¦Door opened by a card (RFID)»
cat: sensors
boards: avr
lib: MFRC522
parts: «RC522 okuyucu, kartlar, LED, 220 Ω direnç¦RC522 reader, cards, LED, 220 Ω resistor»
wiring: «3.3V → 3.3V (5V bozar), GND → GND, RST → pin 9, SDA → pin 10, MOSI → 11, MISO → 12, SCK → 13; Mega'da MOSI 51, MISO 50, SCK 52. RC522 3,3 V'luktur: RST, SDA, MOSI ve SCK için seviye çevirici kullan. Pin 6 → direnç → LED → GND¦3.3V → 3.3V (5V destroys it), GND → GND, RST → pin 9, SDA → pin 10, MOSI → 11, MISO → 12, SCK → 13; on a Mega MOSI 51, MISO 50, SCK 52. The RC522 is a 3.3 V part: use a level shifter for RST, SDA, MOSI and SCK. Pin 6 → resistor → LED → GND»
about: «Kartın numarasını bir listeyle karşılaştırır ve kapıyı üç saniye açar. Tanımadığı kartı listeye yapıştırabileceğin biçimde yazar. Kart numarası kopyalanabilir; gerçek bir kilit için tek başına güvenli değildir.¦Compares the number of the card with a list and opens the door for three seconds. An unknown card is printed in a form you can paste into the list. Card numbers can be copied, so this alone is not safe enough for a real lock.»
try: «Kendi kartını okut, monitördeki satırı listeye yapıştır ve “isim” yerine adını yaz.¦Hold your own card to the reader, paste the printed line into the list and write your name instead of “name”.»
---
#include <MFRC522.h>
#include <SPI.h>

struct «Kart¦Card» {
  byte «uzunluk¦size»;  // «Numara 4 ya da 7 bayttır.¦The number has 4 or 7 bytes.»
  byte uid[7];
  const char *«ad¦name»;
};
const «Kart¦Card» «LISTE¦LIST»[] = {
  {4, {0x12, 0x34, 0x56, 0x78}, "Ayse"},
  {7, {0x04, 0xA1, 0xB2, 0xC3, 0xD4, 0xE5, 0xF6}, "Can"},
};
const int «KAPI¦DOOR» = 6;
MFRC522 «okuyucu¦reader»(10, 9);  // SDA, RST
bool «hazir¦ready» = false;
unsigned long «acilis¦openedAt» = 0, «sonDeneme¦lastTry» = 0;

const «Kart¦Card» *«bul¦find»(const MFRC522::Uid &u) {
  for (const «Kart¦Card» &k : «LISTE¦LIST»)
    if (k.«uzunluk¦size» == u.size && !memcmp(k.uid, u.uidByte, u.size)) return &k;
  return nullptr;
}

void «satirYaz¦printLine»(const MFRC522::Uid &u) {
  Serial.print("{");
  Serial.print(u.size);
  Serial.print(", {");
  for (byte i = 0; i < u.size; i++) {
    Serial.print(i ? ", 0x" : "0x");
    Serial.print(u.uidByte[i], HEX);
  }
  Serial.println("}, \"«isim¦name»\"},");
}

void setup() {
  pinMode(«KAPI¦DOOR», OUTPUT);
  Serial.begin(115200);
  SPI.begin();
}

void loop() {
  if (digitalRead(«KAPI¦DOOR») && millis() - «acilis¦openedAt» >= 3000) digitalWrite(«KAPI¦DOOR», LOW);

  // «İki saniyede bir sürüm numarasını sor: 0x00 ya da 0xFF gelirse hatta kimse yok.¦Ask for the version every two seconds: 0x00 or 0xFF means nobody is there.»
  if (millis() - «sonDeneme¦lastTry» >= 2000) {
    «sonDeneme¦lastTry» = millis();
    byte «surum¦version» = «okuyucu¦reader».PCD_ReadRegister(MFRC522::VersionReg);
    bool «var¦there» = «surum¦version» != 0x00 && «surum¦version» != 0xFF;
    if («var¦there» && !«hazir¦ready») Serial.println("«Okuyucu hazir, kart okut¦Reader ready, hold a card to it»");
    if (!«var¦there») Serial.println("«RC522 cevap vermiyor: 3.3V ve SPI kablolarini kontrol et¦RC522 does not answer: check 3.3V and the SPI wires»");
    if (!«var¦there» || !«hazir¦ready») «okuyucu¦reader».PCD_Init();
    «hazir¦ready» = «var¦there»;
  }
  if (!«hazir¦ready» || !«okuyucu¦reader».PICC_IsNewCardPresent() || !«okuyucu¦reader».PICC_ReadCardSerial()) return;

  if (const «Kart¦Card» *k = «bul¦find»(«okuyucu¦reader».uid)) {
    Serial.print("«Hos geldin¦Welcome», ");
    Serial.println(k->«ad¦name»);
    digitalWrite(«KAPI¦DOOR», HIGH);
    «acilis¦openedAt» = millis();
  } else {
    Serial.print("«Taninmayan kart¦Unknown card»: ");
    «satirYaz¦printLine»(«okuyucu¦reader».uid);
  }
  «okuyucu¦reader».PICC_HaltA();  // «Kart çekilip yeniden yaklaşana kadar bir daha sayılmaz.¦The card does not count again until it is taken away and comes back.»
}
