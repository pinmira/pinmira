name: «Melodi¦Melody»
title: «Melodi çal¦Play a melody»
cat: digital
boards: avr
parts: «Pasif buzzer, 220 Ω direnç¦Passive buzzer, 220 Ω resistor»
wiring: «Pin 8 → 220 Ω direnç → buzzer → GND¦Pin 8 → 220 Ω resistor → buzzer → GND»
about: «tone() pini belirli bir frekansta açıp kapatır; kulağa nota gibi gelir. Notalar ve süreleri iki sütunlu bir tabloda durur.¦tone() switches a pin at a given frequency, which sounds like a note. Notes and lengths are kept in a small table.»
try: «VURUS değerini küçült; aynı melodi hızlanır.¦Make BEAT smaller and the same melody gets faster.»
---
const int BUZZER = 8;
const int «VURUS¦BEAT» = 220;  // «Bir vuruş, milisaniye¦One beat in milliseconds»

struct Nota {
  int hz;  // «0: sus¦0: silence»
  int «vurus¦beats»;
};
// «Do majör dizisi, sonra inişli bir bitiş.¦The C major scale, then a falling end.»
const Nota «MELODI¦MELODY»[] = {{262, 1}, {294, 1}, {330, 1}, {349, 1}, {392, 1}, {440, 1}, {494, 1}, {523, 2}, {0, 1}, {523, 1}, {392, 1}, {330, 1}, {262, 3}};

void setup() {
  pinMode(BUZZER, OUTPUT);
}

void loop() {
  for (const Nota &n : «MELODI¦MELODY») {
    int «sure¦length» = n.«vurus¦beats» * «VURUS¦BEAT»;
    if (n.hz) tone(BUZZER, n.hz, «sure¦length» * 9 / 10);  // «Notalar arasında küçük bir boşluk kalır.¦Leaves a small gap between notes.»
    delay(«sure¦length»);
  }
  delay(1500);
}
