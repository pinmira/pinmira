name: «Zar¦Dice»
title: «Her açılışta farklı zar¦Dice that differ after every start»
cat: basics
boards: avr
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «random() her açılışta aynı sırayla başlar. Başlangıç değerini ilk basışın mikrosaniyesinden alınca sıra her seferinde değişir, çünkü kimse aynı anı iki kez tutturamaz.¦random() starts with the same sequence every time. Taking the seed from the microsecond of the first press changes it, because nobody hits the same moment twice.»
try: «randomSeed satırını sil, kartı iki kez yeniden başlat ve zarları karşılaştır.¦Delete the randomSeed line, restart the board twice and compare the dice.»
---
const int «DUGME¦BUTTON» = 2;

void «basisBekle¦waitForPress»() {
  while (digitalRead(«DUGME¦BUTTON») == LOW) {}  // «Önce bırakılsın.¦Let go first.»
  delay(20);
  while (digitalRead(«DUGME¦BUTTON») == HIGH) {}
  delay(20);  // «Temas titremesi geçsin.¦Let the contact settle.»
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.println("«Zar icin dugmeye bas.¦Press the button to roll.»");
  «basisBekle¦waitForPress»();
  randomSeed(micros());

  // «Zar hileli mi? 6000 atışta her yüz yaklaşık 1000 kez gelmeli.¦Are the dice fair? In 6000 rolls every face should come up about 1000 times.»
  int «sayi¦count»[6] = {0};
  for (int i = 0; i < 6000; i++) «sayi¦count»[random(6)]++;
  for (int i = 0; i < 6; i++) {
    Serial.print(i + 1);
    Serial.print(": ");
    Serial.println(«sayi¦count»[i]);
  }
}

void loop() {
  int a = random(1, 7), b = random(1, 7);  // «Üst sınır dahil değildir: 1 ... 6¦The upper limit is not included: 1 ... 6»
  Serial.print(a);
  Serial.print(" + ");
  Serial.print(b);
  Serial.print(" = ");
  Serial.println(a + b);
  «basisBekle¦waitForPress»();
}
