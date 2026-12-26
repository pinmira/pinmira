name: «Gece_Lambasi¦Night_Light»
title: «Gece lambası¦Night light»
cat: sensors
parts: «Işık direnci (LDR), 10 kΩ direnç¦Light sensor (LDR), 10 kΩ resistor»
wiring: «5V (3,3 V kartta 3,3V) → LDR → A0 → 10 kΩ → GND¦5V (3.3V on a 3.3 V board) → LDR → A0 → 10 kΩ → GND»
about: «Karanlıkta yanar. Yakma ve söndürme için iki ayrı eşik kullanır; tek eşikle lamba sınırda titrerdi.¦Turns on in the dark. It uses two limits, one for on and one for off; with a single one the light would flicker at the border.»
try: «İki eşiği de 400 yap ve değeri sınırda gezdir.¦Set both limits to 400 and move the value around the border.»
---
const int «KARANLIK¦DARK» = 350, «AYDINLIK¦BRIGHT» = 450;
bool «yaniyor¦on» = false;

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  int «isik¦light» = analogRead(A0);
  if («isik¦light» < «KARANLIK¦DARK») «yaniyor¦on» = true;
  else if («isik¦light» > «AYDINLIK¦BRIGHT») «yaniyor¦on» = false;
  // «Arada kalırsa eski hâli korunur.¦In between, it stays as it was.»
  digitalWrite(LED_BUILTIN, «yaniyor¦on» ? HIGH : LOW);
  Serial.print("«isik¦light»:");
  Serial.print(«isik¦light»);
  Serial.print(" «lamba¦lamp»:");
  Serial.println(«yaniyor¦on» * 100);
  delay(50);
}
