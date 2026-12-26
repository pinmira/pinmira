name: «Sicaklik_Birimleri¦Temperature_Units»
title: «Sıcaklık çevirici: C, F, K¦Temperature converter: C, F, K»
cat: basics
about: «Üç birim arasında altı ayrı formül yazmak yerine her değer önce Celsius'a, sonra istenen birime çevrilir: birim başına iki satır yeter. Mutlak sıfırın altındaki değerleri kabul etmez.¦Instead of six formulas between three units, every value is first turned into Celsius and then into the unit you want: two lines per unit are enough. Values below absolute zero are refused.»
try: «Monitörden 25C, 98.6F ya da 300K gönder. Sonra 9.0 / 5 yerine 9 / 5 yaz: tam sayı bölmesi 1 verir ve bütün F değerleri yanlış çıkar.¦Send 25C, 98.6F or 300K from the monitor. Then write 9 / 5 instead of 9.0 / 5: dividing whole numbers gives 1, and every F value comes out wrong.»
---
const char «BIRIM¦UNIT»[] = "CFK";

float «celsiusYap¦toCelsius»(float x, char «birim¦unit») {
  if («birim¦unit» == 'F') return (x - 32) * 5 / 9;
  if («birim¦unit» == 'K') return x - 273.15;
  return x;
}

float «celsiustan¦fromCelsius»(float c, char «birim¦unit») {
  if («birim¦unit» == 'F') return c * (9.0 / 5) + 32;
  if («birim¦unit» == 'K') return c + 273.15;
  return c;
}

void «cevir¦convert»(float x, char «birim¦unit») {
  float c = «celsiusYap¦toCelsius»(x, «birim¦unit»);
  Serial.print(x);
  Serial.print(' ');
  Serial.print(«birim¦unit»);
  if (c < -273.15) {
    Serial.println("«: bundan soguk olamaz¦: nothing can be this cold»");
    return;
  }
  for (const char *b = «BIRIM¦UNIT»; *b; b++) {
    if (*b == «birim¦unit») continue;
    Serial.print(" = ");
    Serial.print(«celsiustan¦fromCelsius»(c, *b));
    Serial.print(' ');
    Serial.print(*b);
  }
  Serial.println();
}

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(50);
  «cevir¦convert»(100, 'C');
  «cevir¦convert»(-40, 'C');  // «İki ölçeğin buluştuğu nokta¦Where the two scales meet»
  «cevir¦convert»(0, 'K');
  Serial.println("«Sen de gonder, ornegin 25C¦Now send your own, such as 25C»");
}

void loop() {
  if (!Serial.available()) return;
  char «satir¦line»[16];
  byte n = Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1);
  «satir¦line»[n] = 0;

  char *«son¦rest»;
  float x = strtod(«satir¦line», &«son¦rest»);  // «Sayının bittiği yeri de söyler.¦Also tells where the number ends.»
  while (*«son¦rest» == ' ') «son¦rest»++;
  char «birim¦unit» = toupper(*«son¦rest»);
  if («son¦rest» != «satir¦line» && «birim¦unit» && strchr(«BIRIM¦UNIT», «birim¦unit»)) «cevir¦convert»(x, «birim¦unit»);
  else Serial.println("«Sayi ve birim yaz: 25C, 77F, 300K¦Write a number and a unit: 25C, 77F, 300K»");
}
