name: «Joystick¦Joystick»
title: «Joystick: merkez ve ölü bölge¦Joystick: centre and dead zone»
cat: analog
boards: avr,pico
parts: «İki eksenli joystick modülü¦Two-axis joystick module»
wiring: «VRx → A0, VRy → A1, +5V → 5V, GND → GND (Pico'da 5V yerine 3V3)¦VRx → A0, VRy → A1, +5V → 5V, GND → GND (3V3 instead of 5V on a Pico)»
about: «Bırakılan bir joystick tam ortada durmaz ve değeri titrer. Program merkezi açılışta öğrenir, çevresindeki küçük bölgeyi 0 sayar ve kalanını -100 ile 100 arasına yayar.¦A joystick that is let go does not rest exactly in the middle, and its value trembles. The program learns the centre at the start, takes a small zone around it as 0 and spreads the rest over -100 to 100.»
try: «OLU değerini 0 yap: dokunmadığın hâlde sayılar oynar. Grafikte iki ekseni birlikte izle.¦Set DEAD to 0: the numbers move although you do not touch it. Watch both axes in the plotter.»
---
const int «OLU¦DEAD» = 30;  // «Merkezin iki yanındaki ölü bölge¦Dead zone on each side of the centre»
int «ortaX¦centreX», «ortaY¦centreY»;

int «ortaBul¦findCentre»(int pin) {
  long «toplam¦sum» = 0;
  for (int i = 0; i < 32; i++) «toplam¦sum» += analogRead(pin);
  int «orta¦centre» = «toplam¦sum» / 32;
  // «Açılışta kol itilmişse bu merkez değildir.¦If the stick was pushed at the start, this is not the centre.»
  return «orta¦centre» > 350 && «orta¦centre» < 670 ? «orta¦centre» : 512;
}

int «yuzde¦percent»(int «ham¦raw», int «orta¦centre») {
  int «fark¦offset» = «ham¦raw» - «orta¦centre»;
  if (abs(«fark¦offset») <= «OLU¦DEAD») return 0;
  // «Ölü bölgenin kenarı 0 sayılır; yoksa değer 0'dan bir anda yukarı sıçrardı.¦The edge of the dead zone counts as 0; otherwise the value would jump when leaving it.»
  if («fark¦offset» > 0) return map(«fark¦offset», «OLU¦DEAD», 1023 - «orta¦centre», 0, 100);
  return -map(-«fark¦offset», «OLU¦DEAD», «orta¦centre», 0, 100);
}

void setup() {
  Serial.begin(115200);
  «ortaX¦centreX» = «ortaBul¦findCentre»(A0);
  «ortaY¦centreY» = «ortaBul¦findCentre»(A1);
}

void loop() {
  Serial.print("x:");
  Serial.print(«yuzde¦percent»(analogRead(A0), «ortaX¦centreX»));
  Serial.print(" y:");
  Serial.println(«yuzde¦percent»(analogRead(A1), «ortaY¦centreY»));
  delay(50);
}
