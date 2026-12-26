name: «I2C_EEPROM_Sayfa¦I2C_EEPROM_Pages»
title: «AT24C EEPROM'a sayfa sayfa yaz¦Write to an AT24C EEPROM page by page»
cat: bus
parts: «AT24C32 ya da daha büyük EEPROM modülü (çoğu DS3231 modülünün üstünde de vardır)¦AT24C32 or larger EEPROM module (many DS3231 modules carry one too)»
wiring: «SDA → SDA, SCL → SCL, VCC, GND. Çıplak çipte A0, A1, A2 ve WP de GND'ye.¦SDA → SDA, SCL → SCL, VCC, GND. With a bare chip also A0, A1, A2 and WP to GND.»
about: «Çip bir sayfanın sonuna gelince sıradakine geçmez, aynı sayfanın başına döner ve oradaki veriyi ezer. Bu yüzden yazı sayfa sınırında bölünür ve her parçadan sonra çipin yazmayı bitirmesi beklenir.¦At the end of a page the chip does not go on to the next one; it jumps back to the start of the same page and overwrites what is there. So the data is split at the page border, and after every part the program waits until the chip has finished writing.»
try: «Monitörden uzun bir cümle gönder, sonra kartı yeniden başlat. Modülün adresi 0x57 ise ADRES satırını değiştir.¦Send a long sentence from the monitor, then restart the board. If your module answers at 0x57, change the ADDRESS line.»
---
#include <Wire.h>

const byte «ADRES¦ADDRESS» = 0x50;
const byte «SAYFA¦PAGE» = 32;       // «AT24C32 ve 64'ün sayfası 32 bayt, daha büyüklerinki bunun katıdır.¦32 bytes on AT24C32 and 64, a multiple of it on larger ones.»
const byte «PARCA¦PART» = 16;       // «Uno'da Wire bir seferde en çok 32 bayt taşır; 2'si adrestir.¦On an Uno, Wire carries at most 32 bytes at once, 2 of them the address.»
const unsigned int «YER¦PLACE» = 20;  // «Sayfanın ortası: metin bilerek sınırı aşar.¦The middle of a page: the text crosses the border on purpose.»
const byte «EN_UZUN¦LONGEST» = 60;

void «adresYaz¦sendAddress»(unsigned int «yer¦place») {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write((byte)(«yer¦place» >> 8));
  Wire.write((byte)«yer¦place»);
}

// «Çip yazarken cevap vermez. Sabit süre beklemek yerine cevap gelene kadar sorulur.¦While it writes, the chip does not answer. Instead of a fixed delay, ask until it does.»
bool «hazirOl¦waitReady»() {
  unsigned long «bas¦start» = millis();
  while (millis() - «bas¦start» < 20) {
    Wire.beginTransmission(«ADRES¦ADDRESS»);
    if (Wire.endTransmission() == 0) return true;
  }
  return false;
}

bool «yaz¦writeBytes»(unsigned int «yer¦place», const byte *«veri¦data», unsigned int n) {
  while (n > 0) {
    unsigned int «parca¦part» = «SAYFA¦PAGE» - «yer¦place» % «SAYFA¦PAGE»;  // «Bu sayfada kalan yer¦Room left on this page»
    if («parca¦part» > «PARCA¦PART») «parca¦part» = «PARCA¦PART»;
    if («parca¦part» > n) «parca¦part» = n;
    «adresYaz¦sendAddress»(«yer¦place»);
    Wire.write(«veri¦data», «parca¦part»);
    if (Wire.endTransmission() != 0 || !«hazirOl¦waitReady»()) return false;
    «yer¦place» += «parca¦part»;
    «veri¦data» += «parca¦part»;
    n -= «parca¦part»;
  }
  return true;
}

// «Okumada sayfa sınırı yoktur, yalnız Wire'ın sığası bölünmeyi gerektirir.¦Reading knows no page border; only the size of Wire's buffer calls for parts.»
bool «oku¦readBytes»(unsigned int «yer¦place», byte *«veri¦data», unsigned int n) {
  while (n > 0) {
    int «parca¦part» = n > «PARCA¦PART» ? «PARCA¦PART» : n;
    «adresYaz¦sendAddress»(«yer¦place»);
    if (Wire.endTransmission(false) != 0 || (int)Wire.requestFrom((int)«ADRES¦ADDRESS», «parca¦part») != «parca¦part») return false;
    for (int i = 0; i < «parca¦part»; i++) *«veri¦data»++ = Wire.read();
    «yer¦place» += «parca¦part»;
    n -= «parca¦part»;
  }
  return true;
}

void «goster¦show»() {
  byte n;
  char «metin¦text»[«EN_UZUN¦LONGEST» + 1];
  if (!«oku¦readBytes»(«YER¦PLACE», &n, 1)) {
    Serial.println("«EEPROM cevap vermiyor: kablolara ve adrese bak¦the EEPROM does not answer: check wires and address»");
  } else if (n > «EN_UZUN¦LONGEST») {  // «Boş çipte her bayt 255'tir.¦In an empty chip every byte is 255.»
    Serial.println("«henuz bir sey yazilmamis¦nothing written yet»");
  } else if («oku¦readBytes»(«YER¦PLACE» + 1, (byte *)«metin¦text», n)) {
    «metin¦text»[n] = 0;
    Serial.print("«kayitli metin¦stored text»: ");
    Serial.println(«metin¦text»);
  }
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
  «goster¦show»();
}

void loop() {
  if (!Serial.available()) return;
  char «kayit¦record»[1 + «EN_UZUN¦LONGEST»];
  byte n = Serial.readBytesUntil('\n', «kayit¦record» + 1, «EN_UZUN¦LONGEST»);
  if (n == 0) return;
  char «fazla¦rest»;
  if (n == «EN_UZUN¦LONGEST») while (Serial.readBytesUntil('\n', &«fazla¦rest», 1) == 1) {}  // «Sığmayan harfleri at.¦Drop the letters that do not fit.»
  «kayit¦record»[0] = n;  // «Önce uzunluk, sonra metin¦First the length, then the text»
  if (!«yaz¦writeBytes»(«YER¦PLACE», (const byte *)«kayit¦record», n + 1)) Serial.println("«yazilamadi¦could not write»");
  «goster¦show»();
}
