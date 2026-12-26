name: «Hava_Nasil_Olacak¦Weather_Trend»
title: «Hava nasıl olacak, kaçıncı kattayım? (BMP280 ile basınç)¦What will the weather do, which floor am I on? (pressure with a BMP280)»
cat: sensors
parts: «BMP280 ya da BME280 modülü¦BMP280 or BME280 module»
wiring: «GND → GND, SDA → SDA, SCL → SCL (Uno'da A4 ve A5). VCC (VIN): çip en çok 3,6 V ile çalışır. Üstünde gerilim düzenleyici ve seviye çevirici olan modülü kartın kendi gerilimine bağla. Olmayanı 3.3V'a bağla, 5 V kartta SDA ve SCL için seviye çevirici kullan.¦GND → GND, SDA → SDA, SCL → SCL (A4 and A5 on an Uno). VCC (VIN): the chip works with 3.6 V at most. A module with its own regulator and level shifter goes to the voltage of the board. One without goes to 3.3V and needs a level shifter for SDA and SCL on a 5 V board.»
about: «Tek bir basınç değeri havayı anlatmaz; son üç saatteki değişimi anlatır: hızla düşen basınç rüzgâr ve yağış habercisidir. Sınırlar İngiliz Meteoroloji Dairesi'nin denizciler için kullandığı sınırlardır. Aynı çip bir kat merdiveni de sezer: yere yakınken 1 metre yaklaşık 12 Pa eder.¦One pressure reading says little about the weather; its change over the last three hours does: quickly falling pressure announces wind and rain. The limits are those the Met Office uses for sailors. The same chip even notices one flight of stairs: near the ground, 1 metre is about 12 Pa.»
try: «0 gönder, sonra modülle bir kat yukarı çık: yükseklik yaklaşık 3 m olur. h gönder: örnek bir fırtına günü üç saniyede geçer ve çip olmadan da çalışır.¦Send 0 and carry the module up one floor: the height becomes about 3 m. Send h: the record of a stormy day passes in three seconds, and that works without the chip, too.»
---
#include <Wire.h>

int «adres¦address» = 0;
uint16_t t1, p1;  // «Çipin içindeki düzeltme sayıları¦The correction numbers inside the chip»
int16_t t2, t3, p2, p3, p4, p5, p6, p7, p8, p9;

const byte N = 19;  // «On dakikada bir kayıt: 18 aralık = 3 saat¦One entry every ten minutes: 18 gaps = 3 hours»
float «kayit¦record»[N];
byte «adet¦count» = 0;

bool «oku¦readRegisters»(byte «ilk¦first», byte *d, int n) {
  Wire.beginTransmission(«adres¦address»);
  Wire.write(«ilk¦first»);
  if (Wire.endTransmission(false) != 0 || (int)Wire.requestFrom(«adres¦address», n) != n) return false;
  for (int i = 0; i < n; i++) d[i] = Wire.read();
  return true;
}

bool «yaz¦writeRegister»(byte «yazmac¦register_», byte «deger¦value») {
  Wire.beginTransmission(«adres¦address»);
  Wire.write(«yazmac¦register_»);
  Wire.write(«deger¦value»);
  return Wire.endTransmission() == 0;
}

bool «baslat¦startChip»() {
  byte id = 0, d[24];
  for («adres¦address» = 0x76; «adres¦address» <= 0x77; «adres¦address»++)
    if («oku¦readRegisters»(0xD0, &id, 1) && (id == 0x58 || id == 0x60)) break;
  if («adres¦address» > 0x77 || !«oku¦readRegisters»(0x88, d, 24)) return false;
  t1 = d[0] | d[1] << 8;
  p1 = d[6] | d[7] << 8;
  int16_t *«isaretli¦signed_»[] = {&t2, &t3, &p2, &p3, &p4, &p5, &p6, &p7, &p8, &p9};
  for (byte i = 0; i < 10; i++) {
    byte k = i < 2 ? 2 + 2 * i : 4 + 2 * i;  // «p1 ikisinin arasında durur.¦p1 sits between the two groups.»
    *«isaretli¦signed_»[i] = d[k] | d[k + 1] << 8;
  }
  // «0xF5: yarım saniyede bir ölç, 16'lık süzgeç (kapı çarpması görünmez). 0xF4: sıcaklık x2, basınç x16, sürekli¦0xF5: measure twice a second, filter 16 (a slamming door does not show). 0xF4: temperature x2, pressure x16, running all the time»
  return «yaz¦writeRegister»(0xF5, 0b10010000) && «yaz¦writeRegister»(0xF4, 0b01010111);
}

// «Pascal; okunamazsa 0. Hesap Bosch'un veri sayfasındaki 64 bitlik tam sayı yöntemidir: 32 bit taşar, float yuvarlar.¦Pascal, or 0 if it cannot be read. The sum is the 64-bit whole-number method of the data sheet by Bosch: 32 bits overflow and float rounds.»
float «basinc¦pressure»() {
  byte d[6];
  if (!«oku¦readRegisters»(0xF7, d, 6)) return 0;
  long «hamP¦rawP» = (long)d[0] << 12 | (long)d[1] << 4 | d[2] >> 4;
  long «hamT¦rawT» = (long)d[3] << 12 | (long)d[4] << 4 | d[5] >> 4;

  long a = ((«hamT¦rawT» >> 3) - ((long)t1 << 1)) * t2 >> 11, b = («hamT¦rawT» >> 4) - t1;
  long «sicaklik¦warmth» = a + ((b * b >> 12) * t3 >> 14);  // «Basınç, çipin sıcaklığına göre düzeltilir.¦The pressure is corrected for the temperature of the chip.»

  int64_t x = (int64_t)«sicaklik¦warmth» - 128000;
  int64_t y = x * x * p6 + ((x * p5) << 17) + ((int64_t)p4 << 35);
  x = ((x * x * p3) >> 8) + ((x * p2) << 12);
  x = ((((int64_t)1 << 47) + x) * p1) >> 33;
  if (x == 0) return 0;
  int64_t p = ((((int64_t)(1048576 - «hamP¦rawP») << 31) - y) * 3125) / x;
  x = ((int64_t)p9 * (p >> 13) * (p >> 13)) >> 25;
  y = ((int64_t)p8 * p) >> 19;
  return (((p + x + y) >> 8) + ((int64_t)p7 << 4)) / 256.0;
}

void «kaydaEkle¦remember»(float hPa) {
  if («adet¦count» == N) memmove(«kayit¦record», «kayit¦record» + 1, (--«adet¦count») * sizeof(float));
  «kayit¦record»[«adet¦count»++] = hPa;
}

const char *«yorumla¦describe»(float «fark¦change») {  // «hPa, son üç saatte¦hPa over the last three hours»
  float b = fabs(«fark¦change»);
  if (b < 0.1) return "«degismiyor¦steady»";
  if («fark¦change» > 0) return b < 1.6 ? "«yavas yukseliyor¦rising slowly»" : b < 3.6 ? "«yukseliyor¦rising»" : "«hizla yukseliyor: hava aciyor, ruzgar sert olabilir¦rising quickly: it clears up, the wind may be strong»";
  return b < 1.6 ? "«yavas dusuyor¦falling slowly»" : b < 3.6 ? "«dusuyor: hava bozabilir¦falling: the weather may turn»" : b <= 6 ? "«hizla dusuyor: ruzgar ve yagis bekle¦falling quickly: expect wind and rain»" : "«COK hizla dusuyor: firtina¦falling VERY quickly: a storm»";
}

void «egilimYaz¦printTrend»() {
  if («adet¦count» < N) {
    Serial.print("«egilim icin kalan dakika¦minutes left until the trend»: ");
    Serial.println((N - «adet¦count») * 10);
    return;
  }
  float «fark¦change» = «kayit¦record»[N - 1] - «kayit¦record»[0];
  Serial.print(«fark¦change», 1);
  Serial.print(" hPa / 3 «saat¦h»: ");
  Serial.println(«yorumla¦describe»(«fark¦change»));
}

void «ornekGun¦sampleDay»() {  // «Bir cephe geçiyor: basınç önce ağır, sonra hızla düşer, ardından yükselir.¦A front passes: the pressure falls slowly, then quickly, and rises again.»
  «adet¦count» = 0;
  for (int i = 0; i < 90; i++) {
    float t = i / 6.0;  // «saat¦hours»
    «kaydaEkle¦remember»(1016 - (t < 5 ? 0.2 * t : t < 9 ? 1 + 2.2 * (t - 5) : max(9.8 - 1.8 * (t - 9), 0.0)));
    if (i >= N - 1 && i % 9 == 0) «egilimYaz¦printTrend»();
    delay(30);
  }
  «adet¦count» = 0;
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
}

void loop() {
  static bool «hazir¦ready» = false;
  static float «sifir¦zero» = 0, p = 0;
  static unsigned long «sonYazi¦lastPrint» = 0, «sonKayit¦lastEntry» = 0;

  int c = Serial.read();
  if (c == '0') «sifir¦zero» = p;
  if (c == 'h') «ornekGun¦sampleDay»();

  if (millis() - «sonYazi¦lastPrint» < 1000) return;
  «sonYazi¦lastPrint» = millis();
  if (!«hazir¦ready») {
    «hazir¦ready» = «baslat¦startChip»();
    delay(300);  // «İlk ölçüm bitsin.¦Let the first measurement finish.»
  }
  p = «hazir¦ready» ? «basinc¦pressure»() : 0;
  if (p < 30000) {  // «Çipin ölçtüğü en düşük basınç 300 hPa'dır.¦The chip measures down to 300 hPa.»
    «hazir¦ready» = false;
    Serial.println("«BMP280 bulunamadi: SDA, SCL ve beslemeye bak (h: ornek gun)¦no BMP280 found: check SDA, SCL and power (h: sample day)»");
    return;
  }
  if («sifir¦zero» == 0) «sifir¦zero» = p;

  // «Uluslararası standart atmosfer: 44330 m ve 5,255 bütün altimetrelerde aynıdır.¦International standard atmosphere: 44330 m and 5.255 are the same in every altimeter.»
  Serial.print("hPa:");
  Serial.print(p / 100, 2);
  Serial.print(" «yukseklik_m¦height_m»:");
  Serial.println(44330 * (1 - pow(p / «sifir¦zero», 1 / 5.255)), 1);

  if («adet¦count» == 0 || millis() - «sonKayit¦lastEntry» >= 600000UL) {
    «sonKayit¦lastEntry» = millis();
    «kaydaEkle¦remember»(p / 100);
    «egilimYaz¦printTrend»();
  }
}
