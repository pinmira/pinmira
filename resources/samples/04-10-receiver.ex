name: «Paket_Alicisi¦Packet_Receiver»
title: «Bayt bayt paket alma (durum makinesi)¦Receive a packet byte by byte (state machine)»
cat: serial
about: «Seri port paketi tek parça vermez: baytlar tek tek, araya karışan gürültüyle ya da yarım gelebilir. Alıcı her baytta hangi aşamada olduğunu bilir, hiç beklemez ve bozuk bir paketten sonra kendini toparlar.¦A serial port does not hand over whole packets: bytes come one at a time, with noise in between or with the end missing. The receiver knows its stage at every byte, never waits and recovers after a damaged packet.»
try: «HAT dizisinde bir veri baytını değiştir: o paket atılır, sonraki yine alınır. Gerçek kullanımda al() fonksiyonuna Serial1.read() ver.¦Change a data byte in LINE: that packet is dropped and the next one still arrives. For real use give Serial1.read() to receive().»
---
// «Paket: 0xAA, uzunluk (1-8), veri, denetim (uzunluk ve verinin XOR'u)¦Packet: 0xAA, length (1-8), data, check (XOR of length and data)»
const byte «BAS¦START» = 0xAA;
const unsigned long «ZAMAN_ASIMI¦TIMEOUT» = 50;

byte «veri¦data»[8], «boy¦length»;
unsigned int «hata¦errors» = 0;

// «Her gelen bayt için çağır. Paket tamamlanınca true döner; içeriği veri ve boy'dadır.¦Call it for every byte. Returns true when a packet is complete; it is then in data and length.»
bool «al¦receive»(byte b) {
  static enum { «BASLIK¦WAIT_START», «UZUNLUK¦WAIT_LENGTH», «VERI¦WAIT_DATA», «DENETIM¦WAIT_CHECK» } «asama¦stage» = «BASLIK¦WAIT_START»;
  static byte n, «denetim¦check»;
  static unsigned long «son¦last» = 0;
  if («asama¦stage» != «BASLIK¦WAIT_START» && millis() - «son¦last» > «ZAMAN_ASIMI¦TIMEOUT») {
    «hata¦errors»++;
    «asama¦stage» = «BASLIK¦WAIT_START»;  // «Yarım kalmış paketi unut.¦Forget the packet that was never finished.»
  }
  «son¦last» = millis();

  switch («asama¦stage») {
    case «BASLIK¦WAIT_START»:
      if (b == «BAS¦START») «asama¦stage» = «UZUNLUK¦WAIT_LENGTH»;
      break;
    case «UZUNLUK¦WAIT_LENGTH»:
      if (b == 0 || b > sizeof(«veri¦data»)) {  // «Dizinin dışına yazmayı bu satır önler.¦This line prevents writing past the array.»
        «hata¦errors»++;
        «asama¦stage» = «BASLIK¦WAIT_START»;
      } else {
        «boy¦length» = «denetim¦check» = b;
        n = 0;
        «asama¦stage» = «VERI¦WAIT_DATA»;
      }
      break;
    case «VERI¦WAIT_DATA»:
      «veri¦data»[n++] = b;
      «denetim¦check» ^= b;
      if (n == «boy¦length») «asama¦stage» = «DENETIM¦WAIT_CHECK»;
      break;
    case «DENETIM¦WAIT_CHECK»:
      «asama¦stage» = «BASLIK¦WAIT_START»;
      if (b == «denetim¦check») return true;
      «hata¦errors»++;
      break;
  }
  return false;
}

// «Hattan gelen baytların taklidi¦Stands in for the bytes on the line»
const byte «HAT¦LINE»[] = {
  0x13, 0x07,                    // «gürültü¦noise»
  0xAA, 3, 10, 20, 30, 3,        // «doğru: 3 ^ 10 ^ 20 ^ 30 = 3¦good: 3 ^ 10 ^ 20 ^ 30 = 3»
  0xAA, 2, 40, 99, 0x00,         // «denetim tutmuyor¦check does not match»
  0xAA, 1, 50, 51,               // «hemen ardından doğru bir paket¦a good packet right after it»
  0xAA, 4, 60                    // «yarım kaldı¦never finished»
};

void setup() {
  Serial.begin(115200);
}

void loop() {
  for (byte b : «HAT¦LINE») {
    if («al¦receive»(b)) {
      Serial.print("«paket¦packet»:");
      for (byte i = 0; i < «boy¦length»; i++) {
        Serial.print(' ');
        Serial.print(«veri¦data»[i]);
      }
      Serial.println();
    }
  }
  delay(1000);
  Serial.print("«hata¦errors»: ");
  Serial.println(«hata¦errors»);
}
