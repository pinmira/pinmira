name: «Dugme_Sicramasi¦Debounce»
title: «Düğme sıçraması¦Button bounce»
cat: digital
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Düğmenin teması basılınca birkaç milisaniye titrer ve kart bunu çok sayıda basış sanır. Değer 20 ms aynı kalmadan basış kabul edilmez.¦The contact of a button trembles for some milliseconds and the board sees many presses. A press only counts when the value has stayed the same for 20 ms.»
try: «BEKLE değerini 0 yap ve gerçek düğmeyle bas: bir basışta birden çok sayar.¦Set SETTLE to 0 and press a real button: one press counts several times.»
---
const int «DUGME¦BUTTON» = 2;
const unsigned long «BEKLE¦SETTLE» = 20;

int «kararli¦stable» = HIGH;
int «sonOkunan¦lastRead» = HIGH;
unsigned long «degisim¦changedAt» = 0;
int «basis¦presses» = 0;

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  int «simdi¦now» = digitalRead(«DUGME¦BUTTON»);
  if («simdi¦now» != «sonOkunan¦lastRead») {
    «sonOkunan¦lastRead» = «simdi¦now»;
    «degisim¦changedAt» = millis();
  }
  if («simdi¦now» != «kararli¦stable» && millis() - «degisim¦changedAt» >= «BEKLE¦SETTLE») {
    «kararli¦stable» = «simdi¦now»;
    if («kararli¦stable» == LOW) {  // «Yalnız basıldığı an, basılı kaldığı sürece değil.¦Only at the moment of the press, not while it is held.»
      «basis¦presses»++;
      digitalWrite(LED_BUILTIN, «basis¦presses» % 2);
      Serial.print("«basis¦presses»: ");
      Serial.println(«basis¦presses»);
    }
  }
}
