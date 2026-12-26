name: «Uc_Algilayici_Oylama¦Vote_of_Three»
title: «Üç algılayıcıyla oylama¦Vote of three sensors»
cat: sensors
parts: «Aynı türden üç analog algılayıcı; denemek için üç potansiyometre¦Three analog sensors of the same kind; three potentiometers for a test»
boards: avr,pico
wiring: «Algılayıcıların çıkışları → A0, A1, A2. Potansiyometrelerin uçları 5V (3,3 V kartta 3,3V) ve GND¦Outputs of the sensors → A0, A1, A2. Ends of the potentiometers to 5V (3.3V on a 3.3 V board) and GND»
about: «İki algılayıcı farklı söylerse hangisinin yanıldığı bilinemez; üç taneyle çoğunluk karar verir. Ortadaki değer kullanılır, çünkü ortalamayı tek bir bozuk algılayıcı bile kaydırır. Ondan uzun süre ayrı kalan algılayıcı arızalı sayılır.¦When two sensors disagree, you cannot know which one is wrong; with three, the majority decides. The middle value is used, because a single broken sensor would shift the mean. One that stays away from it for long is reported as faulty.»
try: «Birini yavaşça değiştir: sonuç kıpırdamaz ve arıza yazılır. Sonra ikisini birden değiştir: artık çoğunluk yoktur.¦Move one of them slowly: the result does not budge and a fault is reported. Then move two of them: now there is no majority.»
---
const int PIN[3] = {A0, A1, A2};
const int «YAKIN¦CLOSE» = 40;                  // «Bu kadar yakın değerler aynı şeyi söyler.¦Values this close say the same.»
const unsigned long «SABIR¦PATIENCE» = 1000;  // «ms. Kısa bir sapma arıza değildir.¦ms. A short deviation is not a fault.»
unsigned long «sonIyi¦lastGood»[3];

int «ortadaki¦middle»(int a, int b, int c) {
  return max(min(a, b), min(max(a, b), c));
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  int x[3], «uyan¦agree» = 0;
  for (int i = 0; i < 3; i++) x[i] = analogRead(PIN[i]);
  int «sonuc¦result» = «ortadaki¦middle»(x[0], x[1], x[2]);

  bool «ariza¦fault»[3];
  for (int i = 0; i < 3; i++) {
    if (abs(x[i] - «sonuc¦result») <= «YAKIN¦CLOSE») {
      «uyan¦agree»++;  // «Ortadaki kendisiyle hep uyuşur; en az bir tane daha gerekir.¦The middle one always agrees with itself; at least one more is needed.»
      «sonIyi¦lastGood»[i] = millis();
    }
    «ariza¦fault»[i] = millis() - «sonIyi¦lastGood»[i] > «SABIR¦PATIENCE»;
  }

  for (int i = 0; i < 3; i++) {
    Serial.print(x[i]);
    Serial.print(«ariza¦fault»[i] ? "! " : "  ");
  }
  if («uyan¦agree» >= 2) {
    Serial.print("-> ");
    Serial.println(«sonuc¦result»);
  } else {
    Serial.println("-> «cogunluk yok, sonuca guvenme¦no majority, do not trust the result»");
  }
  delay(250);
}
