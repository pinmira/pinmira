name: «Guvenli_Paket¦Safe_Packet»
title: «Bozulmayı fark eden paket (CRC)¦Packets that notice errors (CRC)»
cat: serial
about: «Veri bir başlangıç baytı, uzunluk ve denetim koduyla gönderilir. Hatta tek bit bozulsa alıcı fark eder.¦Data is sent with a start byte, a length and a check code. If a single bit changes on the way, the receiver notices.»
try: «Program her beşinci paketi bilerek bozar. Bozma satırını kaldır ve hataların bittiğini gör.¦Every fifth packet is damaged on purpose. Remove that line and the errors stop.»
---
const byte «BAS¦START» = 0xAA;

byte crc8(const byte *p, byte n) {  // «Çokterim 0x07¦Polynomial 0x07»
  byte c = 0;
  while (n--) {
    c ^= *p++;
    for (byte i = 0; i < 8; i++) c = c & 0x80 ? (c << 1) ^ 0x07 : c << 1;
  }
  return c;
}

byte «paketle¦pack»(const byte *«veri¦data», byte n, byte *«cikis¦out») {
  «cikis¦out»[0] = «BAS¦START»;
  «cikis¦out»[1] = n;
  memcpy(«cikis¦out» + 2, «veri¦data», n);
  «cikis¦out»[2 + n] = crc8(«cikis¦out» + 1, n + 1);
  return n + 3;
}

bool «ac¦unpack»(const byte *p, byte n, int &«deger¦value») {
  if (n < 3 || p[0] != «BAS¦START» || p[1] != n - 3 || p[1] != sizeof(«deger¦value»)) return false;
  if (crc8(p + 1, n - 2) != p[n - 1]) return false;
  memcpy(&«deger¦value», p + 2, sizeof(«deger¦value»));
  return true;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  static int «sayac¦counter» = 0;
  byte «paket¦packet»[16];
  int «gelen¦received»;
  «sayac¦counter»++;
  byte n = «paketle¦pack»((const byte *)&«sayac¦counter», sizeof(«sayac¦counter»), «paket¦packet»);
  if («sayac¦counter» % 5 == 0) «paket¦packet»[3] ^= 0x10;  // «Hattaki bozulmayı taklit eder.¦Pretends that the line damaged a bit.»

  if («ac¦unpack»(«paket¦packet», n, «gelen¦received»)) {
    Serial.print("«alindi¦received»: ");
    Serial.println(«gelen¦received»);
  } else {
    Serial.println("«bozuk paket, atildi¦damaged packet, dropped»");
  }
  delay(300);
}
