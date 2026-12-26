name: «Dugme¦Button»
title: «Düğme¦Button»
cat: digital
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND. Dış direnç gerekmez.¦Pin 2 → button → GND. No external resistor needed.»
about: «INPUT_PULLUP pini çipin içinden 5 V'a çeker. Düğme basılı değilken 1, basılıyken 0 okunur.¦INPUT_PULLUP pulls the pin to 5 V inside the chip. It reads 1 when the button is released and 0 when it is pressed.»
try: «Simülatörde D2 kutusuna tıkla; düğmeye basmış olursun.¦Click the D2 box in the simulator to press the button.»
---
const int «DUGME¦BUTTON» = 2;

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  digitalWrite(LED_BUILTIN, «basili¦pressed» ? HIGH : LOW);
}
