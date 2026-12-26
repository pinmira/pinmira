name: «Hizli_Sinus¦Fast_Sine»
title: «Tablodan hızlı sinüs¦Fast sine from a table»
cat: math
about: «Sinüsün dörtte biri bilinince gerisi aynalanarak bulunur; 65 baytlık tablo bütün daireye yeter. Açı 0-255 arası bir bayt olduğu için tam turda kendiliğinden başa döner. Ses, LED ve motor dalgaları böyle üretilir.¦Once a quarter of the sine is known, the rest follows by mirroring; a table of 65 bytes covers the whole circle. The angle is a byte from 0 to 255, so it starts again by itself after a full turn. Waves for sound, LEDs and motors are made this way.»
try: «Süreleri karşılaştır, sonra grafiği aç: iki çizgi üst üste biner. Açıya 64 eklersen kosinüs elde edersin.¦Compare the times, then open the plotter: both lines lie on top of each other. Add 64 to the angle and you get the cosine.»
---
int8_t «ceyrek¦quarter»[65];  // «0 ... 90 derece için 0 ... 127¦0 ... 127 for 0 ... 90 degrees»

int «hizliSin¦fastSin»(byte «aci¦angle») {  // «256 = tam tur; sonuç -127 ... 127¦256 = full turn; result -127 ... 127»
  byte i = «aci¦angle» & 127;  // «Yarım tur içindeki yer¦Place within half a turn»
  if (i > 64) i = 128 - i;  // «90 dereceden sonra geri gelir.¦Goes back after 90 degrees.»
  return «aci¦angle» & 128 ? -«ceyrek¦quarter»[i] : «ceyrek¦quarter»[i];  // «İkinci yarı ters işaretli¦The second half is negative»
}

void setup() {
  Serial.begin(115200);
  for (int i = 0; i <= 64; i++) «ceyrek¦quarter»[i] = lround(127 * sin(i * PI / 128));

  volatile int «sonuc¦result»;  // «Derleyici döngüyü atmasın.¦Keeps the compiler from dropping the loop.»
  unsigned long t = micros();
  for (int i = 0; i < 256; i++) «sonuc¦result» = 127 * sin(i * PI / 128);
  unsigned long «yavas¦slow» = micros() - t;
  t = micros();
  for (int i = 0; i < 256; i++) «sonuc¦result» = «hizliSin¦fastSin»(i);
  unsigned long «hizli¦fast» = micros() - t;
  (void)«sonuc¦result»;

  float «enBuyuk¦largest» = 0;
  for (int i = 0; i < 256; i++) «enBuyuk¦largest» = max(«enBuyuk¦largest», (float)fabs(127 * sin(i * PI / 128) - «hizliSin¦fastSin»(i)));

  Serial.print("sin()  us: ");
  Serial.println(«yavas¦slow» / 256.0);
  Serial.print("«tablo¦table»  us: ");
  Serial.println(«hizli¦fast» / 256.0);
  Serial.print("«en buyuk hata (127 uzerinden)¦largest error (out of 127)»: ");
  Serial.println(«enBuyuk¦largest»);
}

void loop() {
  static byte a = 0;
  Serial.print("sin:");
  Serial.print(127 * sin(a * PI / 128));
  Serial.print(" «tablo¦table»:");
  Serial.println(«hizliSin¦fastSin»(a));
  a += 4;  // «252'den sonra 0¦0 after 252»
  delay(30);
}
