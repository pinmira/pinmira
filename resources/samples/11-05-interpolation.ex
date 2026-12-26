name: «Tablodan_Deger¦Table_Lookup»
title: «Ölçülmüş noktalar arasını doldur¦Fill in between measured points»
cat: math
parts: «Seviye algılayıcısı ya da potansiyometre¦Level sensor or potentiometer»
wiring: «Orta uç → A0, dış uçlar → 5V (3,3 V kartta 3,3V) ve GND¦Middle pin → A0, outer pins → 5V (3.3V on a 3.3 V board) and GND»
about: «Eğri bir algılayıcının ya da yamuk bir deponun formülü çoğu zaman yoktur, ama birkaç noktayı kendin ölçebilirsin. Program ölçümün hangi iki nokta arasında kaldığını bulur ve aradaki düz çizgiden okur.¦A sensor with a curve or a tank with an odd shape often has no formula, but you can measure a few points yourself. The program finds the two points around a reading and reads the value off the straight line between them.»
try: «Depona bilinen miktarda su koy, ham değeri yaz ve tabloyu kendi noktalarınla değiştir. Eğrinin çok döndüğü yere daha sık nokta koy.¦Fill known amounts into your tank, note the raw values and put your own points into the table. Use more points where the curve bends most.»
---
struct «Nokta¦Point» {
  int «ham¦raw»;
  float «litre¦litres»;
};
// «ham değere göre artan sırada olmalı. Bu depo yukarı doğru genişliyor.¦Must be in rising order of raw. This tank gets wider towards the top.»
const «Nokta¦Point» «TABLO¦TABLE»[] = {{100, 0}, {250, 5}, {450, 15}, {700, 40}, {950, 75}};
const int N = sizeof(«TABLO¦TABLE») / sizeof(«TABLO¦TABLE»[0]);

float «tablodan¦lookUp»(int x) {
  // «Uçların dışında tahmin yürütme: ölçmediğin yeri bilemezsin.¦No guessing beyond the ends: you cannot know what you have not measured.»
  if (x <= «TABLO¦TABLE»[0].«ham¦raw») return «TABLO¦TABLE»[0].«litre¦litres»;
  if (x >= «TABLO¦TABLE»[N - 1].«ham¦raw») return «TABLO¦TABLE»[N - 1].«litre¦litres»;
  int i = 1;
  while (x > «TABLO¦TABLE»[i].«ham¦raw») i++;
  const «Nokta¦Point» &a = «TABLO¦TABLE»[i - 1], &b = «TABLO¦TABLE»[i];
  float «oran¦share» = (float)(x - a.«ham¦raw») / (b.«ham¦raw» - a.«ham¦raw»);  // «a'da 0, b'de 1¦0 at a, 1 at b»
  return a.«litre¦litres» + «oran¦share» * (b.«litre¦litres» - a.«litre¦litres»);
}

void setup() {
  Serial.begin(115200);
  for (int x = 0; x <= 1000; x += 125) {
    Serial.print(x);
    Serial.print(" -> ");
    Serial.println(«tablodan¦lookUp»(x));
  }
}

void loop() {
  int «ham¦raw» = analogRead(A0);
  Serial.print("«ham¦raw»:");
  Serial.print(«ham¦raw»);
  Serial.print(" «litre¦litres»:");
  Serial.println(«tablodan¦lookUp»(«ham¦raw»), 1);
  delay(200);
}
