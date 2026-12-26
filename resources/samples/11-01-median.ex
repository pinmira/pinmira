name: «Ortanca_Suzgeci¦Median_Filter»
title: «Ortanca mı ortalama mı?¦Median or mean?»
cat: math
about: «Algılayıcılar arada bir tamamen yanlış bir değer verir. Ortalama bu sıçramayı bütün pencereye yayar; ortanca ise değerleri sıralayıp ortadakini aldığı için onu hiç görmez.¦Now and then a sensor gives a completely wrong value. The mean spreads this spike over the whole window; the median sorts the values and takes the middle one, so it does not see the spike at all.»
try: «Grafiği aç ve üç çizgiyi karşılaştır. N değerini 3 yap: yan yana iki sıçrama artık ortancayı da bozar.¦Open the plotter and compare the three lines. Set N to 3: two spikes close together now get through the median as well.»
---
const int N = 5;  // «Tek sayı olmalı ki bir orta değer olsun.¦Must be odd so that there is a middle value.»
int «pencere¦window»[N];

// «Deneme sinyali: yavaş dalga, az gürültü, yaklaşık 20 ölçümde bir sıçrama. Gerçekte: analogRead(A0)¦Test signal: slow wave, a little noise, a spike about every 20 readings. For real: analogRead(A0)»
int «olc¦measure»() {
  static float «aci¦angle» = 0;
  «aci¦angle» += 0.05;
  if (random(20) == 0) return random(2) ? 1000 : 0;
  return 500 + 200 * sin(«aci¦angle») + random(-5, 6);
}

int «ortanca¦median»(const int *«deger¦values») {
  int «sirali¦sorted»[N];
  for (int i = 0; i < N; i++) {  // «Her değeri, sıralı kopyada yerine sokar. Asıl dizinin sırası bozulmaz.¦Puts each value into its place in a sorted copy. The order of the window is kept.»
    int j = i;
    while (j > 0 && «sirali¦sorted»[j - 1] > «deger¦values»[i]) {
      «sirali¦sorted»[j] = «sirali¦sorted»[j - 1];
      j--;
    }
    «sirali¦sorted»[j] = «deger¦values»[i];
  }
  return «sirali¦sorted»[N / 2];
}

void setup() {
  Serial.begin(115200);
  for (int &x : «pencere¦window») x = «olc¦measure»();
}

void loop() {
  static int «yer¦at» = 0;
  int «ham¦raw» = «olc¦measure»();
  «pencere¦window»[«yer¦at»] = «ham¦raw»;  // «En eskinin yerine yazılır.¦Replaces the oldest one.»
  «yer¦at» = («yer¦at» + 1) % N;

  long «toplam¦sum» = 0;
  for (int x : «pencere¦window») «toplam¦sum» += x;
  Serial.print("«ham¦raw»:");
  Serial.print(«ham¦raw»);
  Serial.print(" «ortalama¦mean»:");
  Serial.print(«toplam¦sum» / N);
  Serial.print(" «ortanca¦median»:");
  Serial.println(«ortanca¦median»(«pencere¦window»));
  delay(30);
}
