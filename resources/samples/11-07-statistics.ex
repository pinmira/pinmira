name: «Istatistik¦Statistics»
title: «Ortalama ve standart sapma (Welford)¦Mean and standard deviation (Welford)»
cat: math
parts: «Potansiyometre ya da algılayıcı¦Potentiometer or sensor»
wiring: «Orta uç → A0, dış uçlar → 5V (3,3 V kartta 3,3V) ve GND¦Middle pin → A0, outer pins → 5V (3.3V on a 3.3 V board) and GND»
about: «Standart sapma ölçümlerin ne kadar dağıldığını söyler. Welford yöntemi hiçbir ölçümü saklamadan her yeni değerle günceller ve büyük kare toplamlarından doğan yuvarlama hatasından kaçınır. Burada bilinen aralığın dışına düşen değeri ayıklamak için kullanılıyor.¦The standard deviation tells how far readings are spread. Welford's method updates it with every value without storing any, and avoids the rounding error of large sums of squares. Here it is used to spot values that fall outside the usual range.»
try: «A0'ı birden oynat: değer önce aykırı sayılır, on kez sürerse yeni durum kabul edilir ve hesap baştan başlar.¦Move A0 suddenly: the value first counts as an outlier; if it lasts for ten readings, it is taken as the new normal and the statistics start again.»
---
struct «Istatistik¦Statistics» {
  unsigned long n = 0;
  float «ortalama¦mean» = 0, m2 = 0;  // «m2: ortalamadan farkların kareleri toplamı¦m2: sum of the squared distances from the mean»

  void «ekle¦add»(float x) {
    n++;
    float «fark¦delta» = x - «ortalama¦mean»;
    «ortalama¦mean» += «fark¦delta» / n;
    m2 += «fark¦delta» * (x - «ortalama¦mean»);  // «Biri eski, biri yeni ortalamayla¦One with the old mean, one with the new»
  }
  float «sapma¦deviation»() const { return n > 1 ? sqrt(m2 / (n - 1)) : 0; }
};

void «yaz¦show»(const «Istatistik¦Statistics» &s) {
  Serial.print("n ");
  Serial.print(s.n);
  Serial.print(", «ortalama¦mean» ");
  Serial.print(s.«ortalama¦mean»);
  Serial.print(", «sapma¦deviation» ");
  Serial.println(s.«sapma¦deviation»(), 3);
}

void setup() {
  Serial.begin(115200);
  «Istatistik¦Statistics» «deneme¦check»;  // «Bilinen sonuç: ortalama 5, sapma 2.138¦Known result: mean 5, deviation 2.138»
  const int «ornek¦sample»[] = {2, 4, 4, 4, 5, 5, 7, 9};
  for (int x : «ornek¦sample») «deneme¦check».«ekle¦add»(x);
  «yaz¦show»(«deneme¦check»);
}

void loop() {
  static «Istatistik¦Statistics» s;
  static int «aykiri¦outliers» = 0;
  int x = analogRead(A0);
  // «Sapma 0 çıkabilir; 2 basamaklık pay, tek adımlık titremeyi aykırı saymaz.¦The deviation can be 0; a margin of 2 steps keeps normal flicker from counting as an outlier.»
  if (s.n >= 20 && fabs(x - s.«ortalama¦mean») > 4 * s.«sapma¦deviation»() + 2) {
    Serial.print("«aykiri¦outlier» ");
    Serial.println(x);
    if (++«aykiri¦outliers» >= 10) {
      s = «Istatistik¦Statistics»();
      «aykiri¦outliers» = 0;
      Serial.println("«yeni durum, bastan¦new normal, starting again»");
    }
  } else {
    «aykiri¦outliers» = 0;
    s.«ekle¦add»(x);
    if (s.n % 50 == 0) «yaz¦show»(s);
  }
  delay(20);
}
