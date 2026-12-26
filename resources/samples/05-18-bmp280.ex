name: «Cip_Kimligi_BMP280¦Chip_Identity_BMP280»
title: «Çipi tanı ve sıcaklığını oku (BMP280)¦Identify a chip and read it (BMP280)»
cat: sensors
parts: «BMP280 ya da BME280 modülü¦BMP280 or BME280 module»
wiring: «GND → GND, SDA → SDA, SCL → SCL (Uno'da A4 ve A5). Çip en çok 3,6 V ile çalışır: üstünde gerilim düzenleyici ve seviye çevirici olmayan bir modülü 3,3V'a bağla, 5 V kartta SDA ve SCL için seviye çevirici kullan.¦GND → GND, SDA → SDA, SCL → SCL (A4 and A5 on an Uno). The chip works with 3.6 V at most: a module without its own regulator and level shifter goes to 3.3V and needs a level shifter for SDA and SCL on a 5 V board.»
about: «Program önce çipin kimlik numarasını sorar: birçok BMP280 aslında BME280 çıkar ya da tersi. Her çipin içinde fabrikada ölçülmüş üç düzeltme sayısı vardır; ham değer ancak bunlarla dereceye çevrilir.¦The program first asks for the identity number of the chip: many a BMP280 turns out to be a BME280, or the other way round. Every chip holds three correction numbers measured at the factory; only with them does the raw value become degrees.»
try: «Parmağını çipin üstüne koy ve grafiği izle. Yüzde birlik değişimler bile görünür.¦Put a finger on the chip and watch the plotter. Even changes of a hundredth of a degree show.»
---
#include <Wire.h>

int «adres¦address» = 0;  // «0x76 ya da 0x77; bulunca yazılır.¦0x76 or 0x77; filled in once found»
uint16_t digT1;            // «Düzeltme sayıları: ilki işaretsiz, diğerleri işaretli¦Correction numbers: the first unsigned, the others signed»
int16_t digT2, digT3;

bool «yaz¦writeRegister»(byte «yazmac¦register_», byte «deger¦value») {
  Wire.beginTransmission(«adres¦address»);
  Wire.write(«yazmac¦register_»);
  Wire.write(«deger¦value»);
  return Wire.endTransmission() == 0;
}

bool «oku¦readRegisters»(byte «ilk¦first», byte *«sonuc¦result», int n) {
  Wire.beginTransmission(«adres¦address»);
  Wire.write(«ilk¦first»);
  if (Wire.endTransmission(false) != 0 || (int)Wire.requestFrom(«adres¦address», n) != n) return false;
  for (int i = 0; i < n; i++) «sonuc¦result»[i] = Wire.read();
  return true;
}

bool «bul¦find»() {
  byte id = 0, d[6];
  for («adres¦address» = 0x76; «adres¦address» <= 0x77; «adres¦address»++)
    if («oku¦readRegisters»(0xD0, &id, 1)) break;  // «0xD0: kimlik¦0xD0: identity»
  if («adres¦address» > 0x77) return false;

  Serial.print("«adres¦address» 0x");
  Serial.print(«adres¦address», HEX);
  Serial.print(", «kimlik¦identity» 0x");
  Serial.print(id, HEX);
  Serial.println(id == 0x58 ? " = BMP280" : id == 0x60 ? " = BME280" : " = «taninmiyor¦unknown»");
  if (id != 0x58 && id != 0x60) return false;

  if (!«oku¦readRegisters»(0x88, d, 6)) return false;  // «0x88'den başlayarak düzeltme sayıları, önce düşük bayt¦Correction numbers from 0x88 on, low byte first»
  digT1 = d[0] | d[1] << 8;
  digT2 = d[2] | d[3] << 8;
  digT3 = d[4] | d[5] << 8;
  return «yaz¦writeRegister»(0xF4, 0b00100011);  // «Sıcaklık 1 kez ölçülsün, basınç kapalı, sürekli çalışma¦Temperature measured once each time, pressure off, running all the time»
}

// «Bosch'un veri sayfasındaki tam sayı formülü; sonuç yüzde bir derece.¦The whole-number formula from the data sheet by Bosch; the result is in hundredths of a degree.»
long «duzelt¦correct»(long «ham¦raw») {
  long a = ((«ham¦raw» >> 3) - ((long)digT1 << 1)) * digT2 >> 11;
  long b = («ham¦raw» >> 4) - digT1;
  b = (b * b >> 12) * digT3 >> 14;
  return ((a + b) * 5 + 128) >> 8;
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
}

void loop() {
  static bool «hazir¦ready» = false;
  byte d[3];
  if (!«hazir¦ready») {
    «hazir¦ready» = «bul¦find»();
    delay(100);  // «İlk ölçüm bitsin.¦Let the first measurement finish.»
  }
  if (!«hazir¦ready» || !«oku¦readRegisters»(0xFA, d, 3)) {
    «hazir¦ready» = false;
    Serial.println("«BMP280 bulunamadi: SDA, SCL ve beslemeyi kontrol et¦No BMP280 found: check SDA, SCL and power»");
    delay(1500);
    return;
  }
  // «20 bitlik ham değer üç bayta yayılır.¦The raw value of 20 bits is spread over three bytes.»
  long «ham¦raw» = (long)d[0] << 12 | (long)d[1] << 4 | d[2] >> 4;
  Serial.print("«derece¦degrees»:");
  Serial.println(«duzelt¦correct»(«ham¦raw») / 100.0, 2);
  delay(200);
}
