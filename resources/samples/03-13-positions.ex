name: «On_Iki_Konum¦Twelve_Positions»
title: «Potansiyometreden 12 konumlu anahtar¦A 12-position switch from a potentiometer»
cat: analog
boards: avr,esp8266,pico
parts: «Potansiyometre¦Potentiometer»
wiring: «Potansiyometrenin ortası → A0, uçları 5V (3,3 V kartta 3,3V) ve GND¦Middle of the potentiometer → A0, ends to 5V (3.3V on a 3.3 V board) and GND»
about: «Değeri 12'ye bölmek yetmez: tam iki konumun sınırında titreyen bir okuma sürekli ileri geri atlar. Burada konum, ancak değer kendi bölgesinden belirgin biçimde çıkınca değişir. Program iki yöntemin kaç kez değiştiğini yan yana sayar.¦Dividing the value by 12 is not enough: a trembling reading right between two positions keeps jumping back and forth. Here the position only changes once the value has clearly left its own area. The program counts the changes of both methods side by side.»
try: «Düğmeyi iki konumun arasında tut ve iki sayacı karşılaştır. Sonra KONUM değerini 5 yap.¦Hold the knob between two positions and compare the two counters. Then set POSITIONS to 5.»
---
const int «KONUM¦POSITIONS» = 12, «GENISLIK¦WIDTH» = 1024 / «KONUM¦POSITIONS»;
const int «PAY¦MARGIN» = «GENISLIK¦WIDTH» / 6;  // «Sınırı geçtikten sonra bu kadar daha gitmeli.¦It has to go this much further after passing the border.»

int «basit¦simple»(int x) {
  return min(x / «GENISLIK¦WIDTH», «KONUM¦POSITIONS» - 1);
}

int «kararli¦steady»(int x, int «simdiki¦current») {
  int «alt¦low» = «simdiki¦current» * «GENISLIK¦WIDTH» - «PAY¦MARGIN», «ust¦high» = («simdiki¦current» + 1) * «GENISLIK¦WIDTH» + «PAY¦MARGIN»;
  return x < «alt¦low» || x >= «ust¦high» ? «basit¦simple»(x) : «simdiki¦current»;
}

int «eskiBasit¦lastSimple», «konum¦position»;
unsigned int «degisimBasit¦changesSimple» = 0, «degisim¦changes» = 0;

void setup() {
  Serial.begin(115200);
  «konum¦position» = «eskiBasit¦lastSimple» = «basit¦simple»(analogRead(A0));
  Serial.println(«konum¦position» + 1);
}

void loop() {
  int x = analogRead(A0);

  if («basit¦simple»(x) != «eskiBasit¦lastSimple») {
    «eskiBasit¦lastSimple» = «basit¦simple»(x);
    «degisimBasit¦changesSimple»++;
  }

  int «yeni¦next» = «kararli¦steady»(x, «konum¦position»);
  if («yeni¦next» != «konum¦position») {
    «konum¦position» = «yeni¦next»;
    «degisim¦changes»++;
    Serial.print("«konum¦position» ");
    Serial.print(«konum¦position» + 1);
    Serial.print("   («degisim¦changes»: ");
    Serial.print(«degisim¦changes»);
    Serial.print(", «basit yontemle¦simple method» ");
    Serial.print(«degisimBasit¦changesSimple»);
    Serial.println(")");
  }
  delay(5);
}
