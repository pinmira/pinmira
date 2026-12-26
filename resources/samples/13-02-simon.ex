name: «Hafiza_Oyunu¦Memory_Game»
title: «Işık ve ses hafıza oyunu¦Light and sound memory game»
cat: games
parts: «4 renkli LED, 5 adet 220 Ω direnç, 4 düğme, pasif buzzer¦4 LEDs of different colours, 5 resistors of 220 Ω, 4 buttons, passive buzzer»
wiring: «Pin 8-11 → direnç → LED → GND. Pin 2-5 → düğme → GND; her düğme kendi LED'inin önünde. Pin 12 → 220 Ω direnç → buzzer → GND¦Pins 8 to 11 → resistor → LED → GND. Pins 2 to 5 → button → GND, each button in front of its LED. Pin 12 → 220 Ω resistor → buzzer → GND»
about: «Işıkların sırasını izle ve düğmelerle tekrarla; her turda sıra bir uzar. Program bütün sırayı saklamaz: aynı tohumla başlayan random() hep aynı sayıları verir, bu yüzden tek bir sayıyı hatırlamak yeter.¦Watch the order of the lights and repeat it with the buttons; it gets one longer every round. The program does not store the order: random() gives the same numbers again when it starts from the same seed, so remembering one number is enough.»
try: «Kaçıncı tura kadar gidebiliyorsun? HIZ değerini 250 yaparak zorlaştır.¦How many rounds can you do? Make it harder with SPEED 250.»
---
const int LED = 8, «DUGME¦BUTTON» = 2, BUZZER = 12;
const int «NOTA¦NOTE»[4] = {262, 330, 392, 523};  // «Do, mi, sol, ince do¦C, E, G, high C»
const int «HIZ¦SPEED» = 400;                      // «Bir ışığın yandığı süre, ms¦How long one light stays on, in ms»
const unsigned long «SURE¦LIMIT» = 5000;          // «Her basış için düşünme süresi¦Time to think for each press»

unsigned long «tohum¦seed» = 0;
int «tur¦round_» = 1;

void «yak¦light»(int i, int «sure¦length») {
  digitalWrite(LED + i, HIGH);
  tone(BUZZER, «NOTA¦NOTE»[i], «sure¦length»);
  delay(«sure¦length»);
  digitalWrite(LED + i, LOW);
  delay(100);
}

int «basilan¦whichButton»() {
  for (int i = 0; i < 4; i++)
    if (digitalRead(«DUGME¦BUTTON» + i) == LOW) return i;
  return -1;
}

// «Basılan düğmeyi verir, süre dolarsa -1¦Returns the pressed button, or -1 when time is up»
int «dugmeBekle¦waitForButton»() {
  unsigned long «bas¦start» = millis();
  while (millis() - «bas¦start» < «SURE¦LIMIT») {
    int i = «basilan¦whichButton»();
    if (i < 0) continue;
    «yak¦light»(i, 150);  // «Bu arada titreşim de biter.¦The bounce is over by then.»
    while («basilan¦whichButton»() == i) {}
    delay(20);
    return i;
  }
  return -1;
}

void «yeniOyun¦newGame»() {
  «tur¦round_» = 1;
  Serial.println("«Yeni oyun: bir dugmeye bas¦New game: press any button»");
  while («basilan¦whichButton»() < 0) {}
  «tohum¦seed» = micros();
  while («basilan¦whichButton»() >= 0) {}
  delay(800);
}

void setup() {
  Serial.begin(115200);
  for (int i = 0; i < 4; i++) {
    pinMode(LED + i, OUTPUT);
    pinMode(«DUGME¦BUTTON» + i, INPUT_PULLUP);
  }
  pinMode(BUZZER, OUTPUT);
  «yeniOyun¦newGame»();
}

void loop() {
  Serial.print("«Tur¦Round» ");
  Serial.println(«tur¦round_»);

  randomSeed(«tohum¦seed»);
  for (int i = 0; i < «tur¦round_»; i++) «yak¦light»(random(4), «HIZ¦SPEED»);

  randomSeed(«tohum¦seed»);  // «Baştan başla: aynı sıra yeniden gelir.¦Start again: the same order comes once more.»
  for (int i = 0; i < «tur¦round_»; i++) {
    if («dugmeBekle¦waitForButton»() == random(4)) continue;
    Serial.print("«Bitti. Tamamladigin tur¦Game over. Rounds completed»: ");
    Serial.println(«tur¦round_» - 1);
    tone(BUZZER, 110, 800);
    delay(1000);
    «yeniOyun¦newGame»();
    return;
  }
  «tur¦round_»++;
  delay(600);
}
