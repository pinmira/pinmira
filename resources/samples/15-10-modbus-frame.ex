name: «Modbus_Cerceve¦Modbus_Frame»
title: «Modbus paketi kur ve çöz (RTU ve TCP)¦Build and read Modbus frames (RTU and TCP)»
cat: bus
about: «Sayaçlar, sürücüler ve sanayi algılayıcıları çoğu zaman Modbus konuşur. Program bir okuma isteği kurar, sonra üç örnek cevabı çözer: doğru, bozuk ve hata bildiren. Son satır aynı isteğin ağ kablosuyla giden hâlidir (Modbus TCP). Cihaz gerekmez; paketleri gerçek hatta RS485 örneğiyle gönderebilirsin.¦Meters, drives and industrial sensors often speak Modbus. The program builds a read request and then takes apart three sample answers: a good one, a damaged one and one that reports an error. The last line is the same request as it travels over a network cable (Modbus TCP). No device needed; the RS485 example shows how to put frames on a real line.»
try: «İsteği cihazının kılavuzundaki örnek paketle karşılaştır. Çoğu kılavuz 40001 yazar, pakete 0 gider: kılavuzdaki numara 1'den başlar.¦Compare the request with the sample frame in the manual of your device. Many manuals say 40001 where the frame carries 0: their numbers start at 1.»
---
const byte «OKU¦READ_HOLDING» = 0x03;

enum «Sonuc¦Result» { «TAMAM¦OK_ANSWER», «KISA¦TOO_SHORT», «BOZUK¦DAMAGED», «BASKASININ¦NOT_OURS», «CIHAZ_HATASI¦DEVICE_ERROR» };
const char *const «METIN¦TEXT»[] = {"«tamam¦ok»", "«cok kisa¦too short»", "«bozuk (CRC)¦damaged (CRC)»", "«beklenen cevap degil¦not the expected answer»", "«cihaz hata bildirdi¦the device reports an error»"};

// «Modbus'ın CRC-16'sı: başlangıç 0xFFFF, çokterim 0xA001¦The CRC-16 of Modbus: start 0xFFFF, polynomial 0xA001»
uint16_t crc16(const byte *p, size_t n) {
  uint16_t crc = 0xFFFF;
  while (n--) {
    crc ^= *p++;
    for (byte i = 0; i < 8; i++) crc = crc & 1 ? (crc >> 1) ^ 0xA001 : crc >> 1;
  }
  return crc;
}

size_t «bitir¦finish»(byte *p, size_t n) {
  uint16_t crc = crc16(p, n);
  p[n] = lowByte(crc);  // «Dikkat: sayılar büyük baytla başlar, yalnız CRC küçük baytla.¦Careful: numbers start with the high byte, only the CRC with the low one.»
  p[n + 1] = highByte(crc);
  return n + 2;
}

size_t «okumaIstegi¦readRequest»(byte *p, byte «cihaz¦device», uint16_t «ilk¦first», uint16_t «adet¦count») {
  p[0] = «cihaz¦device»;
  p[1] = «OKU¦READ_HOLDING»;
  p[2] = highByte(«ilk¦first»);
  p[3] = lowByte(«ilk¦first»);
  p[4] = highByte(«adet¦count»);
  p[5] = lowByte(«adet¦count»);
  return «bitir¦finish»(p, 6);
}

«Sonuc¦Result» «coz¦parse»(const byte *p, size_t n, byte «cihaz¦device», byte «adet¦count», uint16_t *«deger¦values») {
  if (n < 5) return «KISA¦TOO_SHORT»;
  if (crc16(p, n - 2) != (uint16_t)(p[n - 1] << 8 | p[n - 2])) return «BOZUK¦DAMAGED»;  // «CRC doğrulanmadan hiçbir bayta güvenilmez.¦Trust no byte before the CRC is checked.»
  if (p[0] != «cihaz¦device») return «BASKASININ¦NOT_OURS»;
  if (p[1] == («OKU¦READ_HOLDING» | 0x80)) {
    «deger¦values»[0] = p[2];  // «1: bilinmeyen işlev, 2: böyle bir adres yok, 3: değer uygun değil¦1: unknown function, 2: no such address, 3: value not allowed»
    return «CIHAZ_HATASI¦DEVICE_ERROR»;
  }
  if (p[1] != «OKU¦READ_HOLDING» || p[2] != «adet¦count» * 2 || n != (size_t)p[2] + 5) return «BASKASININ¦NOT_OURS»;
  for (byte i = 0; i < «adet¦count»; i++) «deger¦values»[i] = p[3 + 2 * i] << 8 | p[4 + 2 * i];
  return «TAMAM¦OK_ANSWER»;
}

void «yaz¦printHex»(const char *«baslik¦label», const byte *p, size_t n) {
  Serial.print(«baslik¦label»);
  for (size_t i = 0; i < n; i++) {
    Serial.print(p[i] < 16 ? " 0" : " ");
    Serial.print(p[i], HEX);
  }
  Serial.println();
}

// «Modbus TCP: aynı istek, CRC'siz; hatayı TCP yakalar. Başına 7 baytlık bir başlık gelir ve 502 numaralı kapıya gider.¦Modbus TCP: the same request without the CRC, because TCP catches errors. It gets a header of 7 bytes in front and goes to port 502.»
// «Cevap aynı soru numarasıyla döner, böylece birkaç soru birden yolda olabilir.¦The answer comes back with the same question number, so several questions can be on their way at once.»
size_t «tcpYap¦toTcp»(const byte *rtu, size_t n, uint16_t «soru¦question», byte *p) {
  size_t «govde¦body» = n - 2;  // «cihaz numarası + işlev + veri, CRC hariç¦device number + function + data, without the CRC»
  p[0] = highByte(«soru¦question»);
  p[1] = lowByte(«soru¦question»);
  p[2] = p[3] = 0;  // «0: Modbus¦0: Modbus»
  p[4] = highByte(«govde¦body»);
  p[5] = lowByte(«govde¦body»);  // «Bundan sonra kaç bayt gelecek¦How many bytes follow»
  memcpy(p + 6, rtu, «govde¦body»);
  return 6 + «govde¦body»;
}

void «dene¦check»(const char *«baslik¦label», const byte *p, size_t n) {
  uint16_t «deger¦values»[2] = {0, 0};
  «yaz¦printHex»(«baslik¦label», p, n);
  «Sonuc¦Result» s = «coz¦parse»(p, n, 1, 2, «deger¦values»);
  Serial.print("  -> ");
  Serial.print(«METIN¦TEXT»[s]);
  if (s == «TAMAM¦OK_ANSWER» || s == «CIHAZ_HATASI¦DEVICE_ERROR») {
    Serial.print(": ");
    Serial.print(«deger¦values»[0]);
  }
  if (s == «TAMAM¦OK_ANSWER») {
    Serial.print(", ");
    Serial.print(«deger¦values»[1]);
  }
  Serial.println();
}

void setup() {
  Serial.begin(115200);
  byte p[16];
  size_t n = «okumaIstegi¦readRequest»(p, 1, 0, 2);
  «yaz¦printHex»("«istek ¦request»", p, n);
  byte tcp[16];
  size_t «tcpBoy¦tcpSize» = «tcpYap¦toTcp»(p, n, 1, tcp);

  byte «iyi¦good»[16] = {1, «OKU¦READ_HOLDING», 4, 0x00, 0xE6, 0x02, 0x1C};  // «İki değer: 230 ve 540¦Two values: 230 and 540»
  n = «bitir¦finish»(«iyi¦good», 7);
  «dene¦check»("«cevap  ¦answer »", «iyi¦good», n);
  «iyi¦good»[4] ^= 0x01;  // «Hatta bir bit değişti.¦One bit changed on the line.»
  «dene¦check»("«cevap  ¦answer »", «iyi¦good», n);

  byte «hata¦error»[5] = {1, «OKU¦READ_HOLDING» | 0x80, 2};
  n = «bitir¦finish»(«hata¦error», 3);
  «dene¦check»("«cevap  ¦answer »", «hata¦error», n);

  «yaz¦printHex»("«TCP istegi ¦TCP request»", tcp, «tcpBoy¦tcpSize»);
}

void loop() {}
