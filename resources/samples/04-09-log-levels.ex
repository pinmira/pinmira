name: «Kayit_Seviyeleri¦Log_Levels»
title: «Zaman damgalı kayıt ve seviyeler¦Log with levels and time stamps»
cat: serial
about: «Hata ararken her ayrıntı gerekir, bitmiş üründe yalnız sorunlar. Her satırın bir seviyesi vardır; SEVIYE'den daha ayrıntılı olanları derleyici programdan tamamen çıkarır, yani ne yer tutar ne zaman alırlar.¦While looking for a bug you want every detail, in the finished product only the problems. Every line has a level; the compiler leaves out those that are more detailed than LEVEL, so they take neither space nor time.»
try: «SEVIYE'yi AYRINTI yap, sonra HATA: hem yazılanlara hem de Flash / RAM panelindeki boyuta bak.¦Set LEVEL to DETAIL and then to FAULT: look at the lines and at the size in the Flash / RAM panel.»
---
enum { «HATA¦FAULT», «UYARI¦WARNING», «BILGI¦NOTE», «AYRINTI¦DETAIL» };
const int «SEVIYE¦LEVEL» = «BILGI¦NOTE»;

// «Makro, çünkü metnin F() ile Flash'ta kalması ve gereksiz satırın hiç derlenmemesi gerekir.¦A macro, so that the text stays in Flash with F() and unused lines are not built at all.»
#define «KAYIT¦LOG»(«seviye¦level», «metin¦text», «deger¦value») \
  do { if ((«seviye¦level») <= «SEVIYE¦LEVEL») «kayitYaz¦writeLog»(«seviye¦level», F(«metin¦text»), «deger¦value»); } while (0)

void «kayitYaz¦writeLog»(int «seviye¦level», const __FlashStringHelper *«metin¦text», long «deger¦value») {
  unsigned long t = millis();
  char «zaman¦stamp»[20];
  snprintf(«zaman¦stamp», sizeof(«zaman¦stamp»), "[%5lu.%03lu] ", t / 1000, t % 1000);
  Serial.print(«zaman¦stamp»);
  Serial.print("«HUBA¦FWND»"[«seviye¦level»]);  // «Seviyenin ilk harfi¦First letter of the level»
  Serial.print(' ');
  Serial.print(«metin¦text»);
  Serial.print(' ');
  Serial.println(«deger¦value»);
}

void setup() {
  Serial.begin(115200);
  «KAYIT¦LOG»(«BILGI¦NOTE», "«basladi, surum¦started, version»", 3);
}

void loop() {
  static int «tur¦round» = 0;
  int x = analogRead(A0);
  «tur¦round»++;
  «KAYIT¦LOG»(«AYRINTI¦DETAIL», "«olcum¦reading»", x);
  if («tur¦round» % 5 == 0) «KAYIT¦LOG»(«BILGI¦NOTE», "«tur¦round»", «tur¦round»);
  if (x > 900) «KAYIT¦LOG»(«UYARI¦WARNING», "«deger yuksek¦value is high»", x);
  if (x >= 1023) «KAYIT¦LOG»(«HATA¦FAULT», "«algilayici kopuk olabilir¦sensor may be disconnected»", x);
  delay(300);
}
