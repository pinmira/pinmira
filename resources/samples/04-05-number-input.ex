name: «Sayi_Girisi¦Number_Input»
title: «Güvenli sayı girişi¦Safe number input»
cat: serial
about: «Kullanıcı her şeyi yazabilir: harf, boş satır, çok büyük sayı. strtol nerede durduğunu da söyler; böylece “12abc” 12 sanılmaz ve yalnız gerçekten geçerli bir sayı kabul edilir.¦People can type anything: letters, an empty line, a huge number. strtol also tells where it stopped, so “12abc” is not taken for 12 and only a truly valid number is accepted.»
try: «Şunları gönder: 90, 200, 12abc, -5, boş satır, 99999999999. Her biri kendi cevabını alır.¦Send: 90, 200, 12abc, -5, an empty line, 99999999999. Each gets its own answer.»
---
const long «EN_AZ¦LOWEST» = 0, «EN_COK¦HIGHEST» = 180;  // «Bir servonun açısı gibi¦Such as the angle of a servo»

// «Metni sayıya çevirir. Geçersizse nedenini yazar ve false döndürür; sonuca dokunmaz.¦Turns text into a number. If it is not valid, prints why and returns false without touching the result.»
bool «sayiOku¦readNumber»(const char *«metin¦text», long &«sonuc¦result») {
  char *«son¦end»;
  long x = strtol(«metin¦text», &«son¦end», 10);
  bool «rakamVar¦hasDigits» = «son¦end» != «metin¦text»;
  while (*«son¦end» == ' ') «son¦end»++;
  if (!«rakamVar¦hasDigits» || *«son¦end» != 0) {  // «Sayıdan sonra başka bir şey kalmış.¦Something else is left after the number.»
    Serial.println("«sayi degil¦not a number»");
    return false;
  }
  if (x < «EN_AZ¦LOWEST» || x > «EN_COK¦HIGHEST») {  // «long'a sığmayan sayıyı strtol en büyük değere çeker, o da burada takılır.¦If a number does not fit into a long, strtol gives the largest one, which is caught here.»
    Serial.print("«sinir¦limits»: ");
    Serial.print(«EN_AZ¦LOWEST»);
    Serial.print(" ... ");
    Serial.println(«EN_COK¦HIGHEST»);
    return false;
  }
  «sonuc¦result» = x;
  return true;
}

void setup() {
  Serial.begin(115200);
  Serial.println("«Bir aci yaz (0-180):¦Type an angle (0-180):»");
}

void loop() {
  static char «satir¦line»[16];
  static byte n = 0;
  static bool «uzun¦tooLong» = false;
  static long «aci¦angle» = 90;
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c == '\r') return;
  if (c != '\n') {
    if (n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
    else «uzun¦tooLong» = true;  // «Fazlası sessizce kesilmesin, söylensin.¦Do not cut it off silently, say so.»
    return;
  }
  «satir¦line»[n] = 0;
  Serial.print("> ");
  Serial.println(«satir¦line»);
  if («uzun¦tooLong») Serial.println("«satir cok uzun¦line too long»");
  else if («sayiOku¦readNumber»(«satir¦line», «aci¦angle»)) Serial.println("«tamam¦ok»");
  Serial.print("«aci¦angle» = ");
  Serial.println(«aci¦angle»);
  n = 0;
  «uzun¦tooLong» = false;
}
