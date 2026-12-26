name: «Alkis_Anahtari¦Clap_Switch»
title: «İki alkışla açılan ışık¦Light switched by two claps»
cat: digital
parts: «Yükselteçli mikrofon modülü (MAX4466 ya da MAX9814)¦Microphone module with amplifier (MAX4466 or MAX9814)»
wiring: «VCC → 5V (3,3 V kartta 3,3V), GND → GND, OUT → A0¦VCC → 5V (3.3V on a 3.3 V board), GND → GND, OUT → A0»
about: «Tek bir gürültü ışığı yakmamalı: kapı çarpması bir kez, konuşma birçok kez patlar. Program alkışları sayar ve sessizlik gelince karar verir; yalnız tam iki alkış geçerlidir.¦A single noise must not switch the light: a slamming door bangs once, talking makes many peaks. The program counts the claps and decides only when it is quiet again; exactly two claps count.»
try: «Bir, iki ve üç kez alkışla ve monitöre bak. Sonra koşulu 3 yap ve gizli işaretini değiştir.¦Clap once, twice and three times and watch the monitor. Then change the condition to 3 and you have a new secret sign.»
---
const int «ESIK¦LIMIT» = 150;                 // «Orta değerden bu kadar uzaklaşan ses yüksektir.¦A sound this far from the middle value is loud.»
const unsigned long «SONME¦FADE» = 80;        // «ms. Bir alkışın kendi yankısı ikinci alkış sayılmasın.¦ms. The echo of a clap must not count as a second one.»
const unsigned long «SESSIZLIK¦SILENCE» = 600;  // «ms. Bu kadar ses gelmezse sayım biter.¦ms. After this much silence the count is over.»

int «orta¦middle»;
int «alkis¦claps» = 0;
unsigned long «sonSes¦lastLoud» = 0;

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
  long t = 0;
  for (int i = 0; i < 500; i++) t += analogRead(A0);
  «orta¦middle» = t / 500;  // «Ses yokken çıkışın durduğu yer¦Where the output rests without sound»
  Serial.print("«orta deger¦middle value»: ");
  Serial.println(«orta¦middle»);
}

void loop() {
  unsigned long «sessiz¦quiet» = millis() - «sonSes¦lastLoud»;

  if (abs(analogRead(A0) - «orta¦middle») > «ESIK¦LIMIT») {
    if («sessiz¦quiet» > «SONME¦FADE») «alkis¦claps»++;  // «Sessizlikten sonra gelen ilk yüksek ses¦The first loud sound after a silence»
    «sonSes¦lastLoud» = millis();
    return;
  }

  if («alkis¦claps» == 0 || «sessiz¦quiet» < «SESSIZLIK¦SILENCE») return;
  Serial.print(«alkis¦claps»);
  if («alkis¦claps» == 2) {
    digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
    Serial.println(digitalRead(LED_BUILTIN) ? " «alkis: isik acik¦claps: light on»" : " «alkis: isik kapali¦claps: light off»");
  } else {
    Serial.println(" «alkis: sayilmadi¦clap(s): ignored»");
  }
  «alkis¦claps» = 0;
}
