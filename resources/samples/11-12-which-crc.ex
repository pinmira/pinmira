name: «Hangi_CRC¦Which_CRC»
title: «Bu cihaz hangi CRC-16'yı kullanıyor?¦Which CRC-16 does this device use?»
cat: math
about: «“CRC-16” tek bir hesap değildir: aynı veriden çeşidine göre başka sayı çıkar. Çeşitleri ayırmak için hepsi 123456789 metniyle sınanır ve sonuç bilinen değerle karşılaştırılır. Program bir çerçeveyi bütün çeşitlerle deneyip uyanı bulur.¦“CRC-16” is not one calculation: the same data gives another number in each variant. To tell them apart, all of them are tested with the text 123456789 and compared with the known value. The program tries every variant on a frame and finds the one that fits.»
try: «Cihazından gelen bir çerçeveyi onaltılık olarak gönder: 01 03 00 00 00 02 C4 0B. Son iki bayt CRC olmalı.¦Send a frame from your device in hexadecimal: 01 03 00 00 00 02 C4 0B. The last two bytes must be the CRC.»
---
struct «Cesit¦Variant» {
  const char *«ad¦name»;
  uint16_t «polinom¦poly», «baslangic¦start»;
  bool «ters¦reflected»;            // «Bitler sondan başa işlenir.¦The bits are taken from the last to the first.»
  uint16_t «son¦final», «sinama¦check»;  // «Sonda XOR'lanan değer; "123456789" sonucu¦Value XORed at the end; result for "123456789"»
};
const «Cesit¦Variant» «CESIT¦VARIANTS»[] = {
  {"ARC", 0x8005, 0x0000, true, 0x0000, 0xBB3D},
  {"MODBUS", 0x8005, 0xFFFF, true, 0x0000, 0x4B37},
  {"USB", 0x8005, 0xFFFF, true, 0xFFFF, 0xB4C8},
  {"KERMIT", 0x1021, 0x0000, true, 0x0000, 0x2189},
  {"X-25", 0x1021, 0xFFFF, true, 0xFFFF, 0x906E},
  {"XMODEM", 0x1021, 0x0000, false, 0x0000, 0x31C3},
  {"CCITT-FALSE", 0x1021, 0xFFFF, false, 0x0000, 0x29B1},
};

uint16_t «cevir¦mirror»(uint16_t x, byte «bit¦bits») {
  uint16_t y = 0;
  while («bit¦bits»--) {
    y = y << 1 | (x & 1);
    x >>= 1;
  }
  return y;
}

uint16_t «hesapla¦calculate»(const «Cesit¦Variant» &v, const byte *p, size_t n) {
  uint16_t crc = v.«baslangic¦start»;
  while (n--) {
    byte b = *p++;
    crc ^= (uint16_t)(v.«ters¦reflected» ? «cevir¦mirror»(b, 8) : b) << 8;
    for (byte i = 0; i < 8; i++) crc = crc & 0x8000 ? crc << 1 ^ v.«polinom¦poly» : crc << 1;
  }
  return (v.«ters¦reflected» ? «cevir¦mirror»(crc, 16) : crc) ^ v.«son¦final»;
}

void «cerceveyiCoz¦analyse»(const byte *p, size_t n) {
  if (n < 3) {
    Serial.println("«En az uc bayt gerekli¦At least three bytes needed»");
    return;
  }
  uint16_t «gelen¦received» = p[n - 2] << 8 | p[n - 1], «tersi¦swapped» = p[n - 1] << 8 | p[n - 2];
  bool «bulundu¦found» = false;
  for (const «Cesit¦Variant» &v : «CESIT¦VARIANTS») {
    uint16_t crc = «hesapla¦calculate»(v, p, n - 2);
    if (crc != «gelen¦received» && crc != «tersi¦swapped») continue;
    «bulundu¦found» = true;
    Serial.print("-> CRC-16/");
    Serial.print(v.«ad¦name»);
    Serial.println(crc == «gelen¦received» ? "«, once yuksek bayt¦, high byte first»" : "«, once dusuk bayt¦, low byte first»");
  }
  if (!«bulundu¦found») Serial.println("«-> hicbiri uymuyor: cerceve bozuk ya da baska bir CRC¦-> none fits: the frame is damaged or uses another CRC»");
}

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(50);
  for (const «Cesit¦Variant» &v : «CESIT¦VARIANTS») {  // «Kendi kodunu da böyle sına: sonuç tablodakiyle aynı olmalı.¦Test your own code like this: the result must be the one in the table.»
    uint16_t crc = «hesapla¦calculate»(v, (const byte *)"123456789", 9);
    Serial.print(crc, HEX);
    Serial.print(crc == v.«sinama¦check» ? "  «dogru¦right»  " : "  «YANLIS¦WRONG»  ");
    Serial.println(v.«ad¦name»);
  }
  const byte «ORNEK¦SAMPLE»[] = {0x01, 0x03, 0x00, 0x00, 0x00, 0x02, 0xC4, 0x0B};
  Serial.println("01 03 00 00 00 02 C4 0B");
  «cerceveyiCoz¦analyse»(«ORNEK¦SAMPLE», sizeof(«ORNEK¦SAMPLE»));
}

void loop() {
  if (!Serial.available()) return;
  char «satir¦line»[100];
  «satir¦line»[Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1)] = 0;
  byte «veri¦data»[32];
  size_t n = 0;
  char *p = «satir¦line», *«son¦end»;
  while (n < sizeof(«veri¦data»)) {
    long x = strtol(p, &«son¦end», 16);
    if («son¦end» == p || x < 0 || x > 255) break;
    «veri¦data»[n++] = x;
    p = «son¦end»;
  }
  Serial.print(n);
  Serial.println(" «bayt¦bytes»");
  «cerceveyiCoz¦analyse»(«veri¦data», n);
}
