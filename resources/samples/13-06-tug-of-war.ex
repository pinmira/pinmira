name: «Halat_Cekme¦Tug_of_War»
title: «Işıklı halat çekme (iki kişilik)¦Tug of war with light (two players)»
cat: games
parts: «9 LED, 9 adet 220 Ω direnç, 2 düğme¦9 LEDs, 9 resistors of 220 Ω, 2 buttons»
wiring: «Pin 4-12 → direnç → LED → GND, bir sıra hâlinde. Pin 2 → sol düğme → GND, pin 3 → sağ düğme → GND¦Pins 4 to 12 → resistor → LED → GND, in a row. Pin 2 → left button → GND, pin 3 → right button → GND»
about: «Her basış ışığı kendi tarafına bir adım çeker; ucu geçiren kazanır. Yalnız basma anı sayılır, bu yüzden düğmeyi basılı tutmak işe yaramaz. Düğmenin titremesi de fazladan puan veremez.¦Every press pulls the light one step to your side; whoever pulls it past the end wins. Only the moment of pressing counts, so holding the button down does not help. The bounce of a button cannot give extra points either.»
try: «Güçlü oyuncuya zorluk ver: onun GUC değerini 1 bırak, diğerininkini 2 yap.¦Give the stronger player a handicap: leave their POWER at 1 and set the other one to 2.»
---
const int «ILK¦FIRST» = 4, N = 9;
const int «DUGME¦BUTTON»[2] = {2, 3}, «GUC¦POWER»[2] = {1, 1};
const unsigned long «TITREME¦BOUNCE» = 15;  // ms
int «isik¦light» = N / 2, «puan¦score»[2] = {0, 0};

void «goster¦show»() {
  for (int i = 0; i < N; i++) digitalWrite(«ILK¦FIRST» + i, i == «isik¦light» ? HIGH : LOW);
}

// «Oyuncu tam şimdi bastıysa doğru¦True if this player has pressed just now»
bool «basti¦pressed»(int «oyuncu¦player») {
  static bool «durum¦state»[2] = {false, false};
  static unsigned long «degisim¦changedAt»[2] = {0, 0};
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON»[«oyuncu¦player»]) == LOW;
  if («simdi¦now» == «durum¦state»[«oyuncu¦player»] || millis() - «degisim¦changedAt»[«oyuncu¦player»] < «TITREME¦BOUNCE») return false;
  «durum¦state»[«oyuncu¦player»] = «simdi¦now»;
  «degisim¦changedAt»[«oyuncu¦player»] = millis();
  return «simdi¦now»;
}

void «kazandi¦win»(int «oyuncu¦player») {
  «puan¦score»[«oyuncu¦player»]++;
  Serial.print("«sol¦left» ");
  Serial.print(«puan¦score»[0]);
  Serial.print(" - ");
  Serial.print(«puan¦score»[1]);
  Serial.println(" «sag¦right»");
  for (int k = 0; k < 6; k++) {  // «Kazananın yarısı yanıp söner.¦The winner's half blinks.»
    for (int i = 0; i < N / 2; i++) digitalWrite(«ILK¦FIRST» + («oyuncu¦player» ? N - 1 - i : i), k % 2 == 0);
    delay(200);
  }
  «isik¦light» = N / 2;
  «goster¦show»();
}

void setup() {
  for (int i = 0; i < N; i++) pinMode(«ILK¦FIRST» + i, OUTPUT);
  for (int p : «DUGME¦BUTTON») pinMode(p, INPUT_PULLUP);
  Serial.begin(115200);
  «goster¦show»();
}

void loop() {
  bool «sol¦left» = «basti¦pressed»(0), «sag¦right» = «basti¦pressed»(1);  // «İkisi de her turda okunur; kimse öncelikli değildir.¦Both are read every time, so nobody has an advantage.»
  if (!«sol¦left» && !«sag¦right») return;
  if («sol¦left») «isik¦light» -= «GUC¦POWER»[0];
  if («sag¦right») «isik¦light» += «GUC¦POWER»[1];
  if («isik¦light» < 0) «kazandi¦win»(0);
  else if («isik¦light» >= N) «kazandi¦win»(1);
  else «goster¦show»();
}
