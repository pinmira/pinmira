name: «Kesme_Sayaci¦Interrupt_Counter»
title: «Kesme ile sayma¦Counting with an interrupt»
cat: digital
boards: avr
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Pin değişince çip o anki işi bırakıp kısa bir fonksiyon çalıştırır. Kesmede değişen değişken volatile olmalıdır.¦When the pin changes, the chip leaves its work and runs a short function. A variable that changes there must be volatile.»
try: «volatile sözcüğünü sil; uygulama seni hemen uyarır.¦Delete the word volatile; the app warns you at once.»
---
const int «DUGME¦BUTTON» = 2;
volatile unsigned int «basis¦presses» = 0;

void «basildi¦pressed»() {
  «basis¦presses»++;
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(«DUGME¦BUTTON»), «basildi¦pressed», FALLING);
}

void loop() {
  static unsigned int «onceki¦last» = 0;
  noInterrupts();  // «İki baytlık değeri yarım okumamak için.¦The value has two bytes; do not read it half changed.»
  unsigned int «simdi¦now» = «basis¦presses»;
  interrupts();
  if («simdi¦now» != «onceki¦last») {
    «onceki¦last» = «simdi¦now»;
    Serial.print("«basis¦presses»: ");
    Serial.println(«simdi¦now»);
  }
}
