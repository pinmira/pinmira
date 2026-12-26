name: «Yanip_Sonen_LED¦Blink»
title: «Yanıp sönen LED¦Blinking LED»
cat: basics
about: «Karttaki LED'i yarım saniyede bir yakıp söndürür. Her şeyin çalıştığını görmek için ilk deneme budur.¦Turns the LED on the board on and off every half second. The first thing to try, to see that everything works.»
try: «500 değerini 100 yap; LED hızlanır.¦Change 500 to 100 and the LED gets faster.»
---
void setup() {
  pinMode(LED_BUILTIN, OUTPUT);  // «LED'in pini çıkış olacak.¦The LED pin is an output.»
}

void loop() {
  digitalWrite(LED_BUILTIN, HIGH);
  delay(500);  // «500 milisaniye bekle.¦Wait 500 milliseconds.»
  digitalWrite(LED_BUILTIN, LOW);
  delay(500);
}
