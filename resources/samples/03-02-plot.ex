name: «Canli_Grafik¦Live_Plot»
title: «Canlı grafik ve yumuşatma¦Live plot and smoothing»
cat: analog
parts: «Potansiyometre ya da algılayıcı¦Potentiometer or sensor»
wiring: «Orta uç → A0, dış uçlar → 5V (3,3 V kartta 3,3V) ve GND¦Middle pin → A0, outer pins → 5V (3.3V on a 3.3 V board) and GND»
about: «Titrek bir ölçümü iki yolla yumuşatır: son 16 ölçümün ortalaması ve üstel yumuşatma. Üçü birlikte çizilir.¦Smooths a trembling measurement in two ways: the mean of the last 16 values and exponential smoothing. All three are drawn together.»
try: «ORAN değerini 0.02 yap: çizgi daha düz olur ama daha geç yetişir.¦Set RATE to 0.02: the line gets smoother but follows later.»
---
const int N = 16;
const float «ORAN¦RATE» = 0.1;
int «son¦last»[N];
int «yer¦at» = 0;
long «toplam¦sum» = 0;
float «ustel¦smooth» = 0;

void setup() {
  Serial.begin(115200);
}

void loop() {
  int «ham¦raw» = analogRead(A0);
  // «En eskiyi çıkar, yeniyi ekle: her turda 16 sayı toplanmaz.¦Take out the oldest, add the newest: no need to add 16 numbers every time.»
  «toplam¦sum» += «ham¦raw» - «son¦last»[«yer¦at»];
  «son¦last»[«yer¦at»] = «ham¦raw»;
  «yer¦at» = («yer¦at» + 1) % N;
  «ustel¦smooth» += («ham¦raw» - «ustel¦smooth») * «ORAN¦RATE»;

  Serial.print("«ham¦raw»:");
  Serial.print(«ham¦raw»);
  Serial.print(" «ortalama¦mean»:");
  Serial.print(«toplam¦sum» / N);
  Serial.print(" «ustel¦smooth»:");
  Serial.println(«ustel¦smooth»);
  delay(20);
}
