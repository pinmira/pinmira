name: «Fonksiyonlar¦Functions»
title: «Fonksiyon yaz: değer al, sonuç döndür¦Write functions: take values, return a result»
cat: basics
about: «Fonksiyon tek bir iş yapar: değer alır, sonuç döndürür. & ile alınan değişken çağıranın kendi değişkenidir; böylece birden çok sonuç verilebilir.¦A function does one job: it takes values and returns a result. A parameter with & is the caller's own variable, so a function can give back several results.»
try: «ayir satırındaki üç & işaretini sil: fonksiyon kopyaları değiştirir, ekranda hep 0:0:0 görürsün.¦Delete the three & in the line of split: the function then changes copies and you always see 0:0:0.»
---
float «fahrenheitYap¦toFahrenheit»(float «derece¦celsius») {
  return «derece¦celsius» * 9 / 5 + 32;
}

long «buyugu¦larger»(long a, long b) {
  if (a > b) return a;  // «return fonksiyonu hemen bitirir.¦return ends the function at once.»
  return b;
}

// «void: return ile sonuç yok, sonuçlar & ile verilir.¦void: nothing is returned, the results go out through &.»
void «ayir¦split»(unsigned long «toplam¦total», int &«saat¦hours», int &«dakika¦minutes», int &«saniye¦seconds») {
  «saat¦hours» = «toplam¦total» / 3600;
  «dakika¦minutes» = «toplam¦total» / 60 % 60;
  «saniye¦seconds» = «toplam¦total» % 60;
}

void setup() {
  Serial.begin(115200);
  Serial.print("25 C = ");
  Serial.print(«fahrenheitYap¦toFahrenheit»(25));
  Serial.println(" F");
  // «Bir fonksiyonun sonucu diğerine değer olabilir.¦The result of one call can be a value for the next.»
  Serial.print("«en buyuk¦largest»(12, 40, 7) = ");
  Serial.println(«buyugu¦larger»(«buyugu¦larger»(12, 40), 7));
}

void loop() {
  int s = 0, d = 0, n = 0;
  «ayir¦split»(3595 + millis() / 1000, s, d, n);  // «Bir saate 5 saniye kala başlar.¦Starts 5 seconds before a full hour.»
  Serial.print(s);
  Serial.print(':');
  Serial.print(d);
  Serial.print(':');
  Serial.println(n);
  delay(1000);
}
