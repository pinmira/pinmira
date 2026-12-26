name: «Saat_DS3231¦Clock_DS3231»
title: «I2C yazmaçları: DS3231 saati¦I2C registers: the DS3231 clock»
cat: bus
parts: «DS3231 saat modülü ve pili¦DS3231 clock module with its battery»
wiring: «SDA → SDA, SCL → SCL, VCC, GND. Uno'da SDA A4, SCL A5'tir.¦SDA → SDA, SCL → SCL, VCC, GND. On an Uno, SDA is A4 and SCL is A5.»
about: «Çoğu I2C çipi numaralı kutulardan (yazmaç) oluşur: numarayı yazar, sonra okursun. Bu iki küçük işlev kütüphanesiz olarak saati, pil durumunu ve sıcaklığı okur; başka çiplerde yalnız adres ve numaralar değişir.¦Most I2C chips are a row of numbered boxes, the registers: write the number, then read. These two small functions read the time, the battery state and the temperature without a library; for other chips only the address and the numbers change.»
try: «Saati ayarlamak için monitörden 2026-12-24 18:30:00 gibi bir satır gönder. Kartın fişini çekip tak: saat pille yürümeye devam etmiştir.¦Send a line such as 2026-12-24 18:30:00 from the monitor to set the clock. Unplug the board and plug it in again: the clock kept running on its battery.»
---
#include <Wire.h>

const byte DS3231 = 0x68;
const byte «ZAMAN¦REG_TIME» = 0x00, «DURUM¦REG_STATUS» = 0x0F, «SICAKLIK¦REG_TEMPERATURE» = 0x11;

bool «yazmacYaz¦writeRegisters»(byte «no¦reg», const byte *«veri¦data», byte n) {
  Wire.beginTransmission(DS3231);
  Wire.write(«no¦reg»);
  Wire.write(«veri¦data», n);
  return Wire.endTransmission() == 0;
}

bool «yazmacOku¦readRegisters»(byte «no¦reg», byte *«veri¦data», byte n) {
  Wire.beginTransmission(DS3231);
  Wire.write(«no¦reg»);
  if (Wire.endTransmission(false) != 0) return false;  // «false: hattı bırakma, okuma hemen ardından gelir.¦false: keep the bus, the read follows at once.»
  if (Wire.requestFrom((int)DS3231, (int)n) != n) return false;
  for (byte i = 0; i < n; i++) «veri¦data»[i] = Wire.read();
  return true;
}

// «Saat sayıları onluk basamaklar olarak tutar: 59 → 0x59.¦The clock keeps numbers as decimal digits: 59 → 0x59.»
byte «bcdYap¦toBcd»(int v) { return v / 10 * 16 + v % 10; }
byte «bcdOku¦fromBcd»(byte v) { return v / 16 * 10 + v % 16; }

bool «saatiKur¦setClock»(const char *s) {
  int y, a, g, h, m, sn;
  if (sscanf(s, "%d-%d-%d %d:%d:%d", &y, &a, &g, &h, &m, &sn) != 6) return false;
  if (y < 2000 || y > 2099 || a < 1 || a > 12 || g < 1 || g > 31 || h < 0 || h > 23 || m < 0 || m > 59 || sn < 0 || sn > 59) return false;
  byte t[7] = {«bcdYap¦toBcd»(sn), «bcdYap¦toBcd»(m), «bcdYap¦toBcd»(h), 1, «bcdYap¦toBcd»(g), «bcdYap¦toBcd»(a), «bcdYap¦toBcd»(y - 2000)};
  byte «durum¦status»;
  if (!«yazmacYaz¦writeRegisters»(«ZAMAN¦REG_TIME», t, 7) || !«yazmacOku¦readRegisters»(«DURUM¦REG_STATUS», &«durum¦status», 1)) return false;
  «durum¦status» &= 0x7F;  // «Bit 7: "saat bir ara durdu". Artık doğru, silinir.¦Bit 7: "the clock stood still". The time is right now, so clear it.»
  return «yazmacYaz¦writeRegisters»(«DURUM¦REG_STATUS», &«durum¦status», 1);
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
}

void loop() {
  if (Serial.available()) {
    char «satir¦line»[24];
    size_t n = Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1);
    «satir¦line»[n] = 0;
    Serial.println(«saatiKur¦setClock»(«satir¦line») ? "«saat kuruldu¦clock set»" : "«ornek¦example»: 2026-12-24 18:30:00");
  }

  byte t[7], «durum¦status», «derece¦degrees»[2];
  // «Yedi bayt tek seferde: ayrı ayrı okunursa arada dakika değişebilir.¦Seven bytes in one go: read one by one, the minute could change in between.»
  if (!«yazmacOku¦readRegisters»(«ZAMAN¦REG_TIME», t, 7) || !«yazmacOku¦readRegisters»(«DURUM¦REG_STATUS», &«durum¦status», 1) || !«yazmacOku¦readRegisters»(«SICAKLIK¦REG_TEMPERATURE», «derece¦degrees», 2)) {
    Serial.println("«0x68 cevap vermiyor: kablolara bak¦no answer from 0x68: check the wires»");
  } else {
    char s[32];
    snprintf(s, sizeof(s), "%04d-%02d-%02d %02d:%02d:%02d  ", 2000 + «bcdOku¦fromBcd»(t[6]), «bcdOku¦fromBcd»(t[5] & 0x1F), «bcdOku¦fromBcd»(t[4] & 0x3F),
             «bcdOku¦fromBcd»(t[2] & 0x3F), «bcdOku¦fromBcd»(t[1] & 0x7F), «bcdOku¦fromBcd»(t[0] & 0x7F));
    Serial.print(s);
    Serial.print((int16_t)(«derece¦degrees»[0] << 8 | «derece¦degrees»[1]) / 256.0);  // «İşaretli; en küçük adım 0,25¦Signed; the smallest step is 0.25»
    Serial.print(" C");
    Serial.println(«durum¦status» & 0x80 ? "  «saat guvenilir degil, yeniden kur¦time not reliable, set it again»" : "");
  }
  delay(1000);
}
