name: «Doner_Dugme¦Rotary_Encoder»
title: «Döner düğme (enkoder)¦Rotary encoder»
cat: digital
parts: «Mekanik enkoder (KY-040 gibi)¦Mechanical encoder such as KY-040»
wiring: «CLK → pin 2, DT → pin 3, + → 5V (3,3 V kartta 3,3V), GND → GND¦CLK → pin 2, DT → pin 3, + → 5V (3.3V on a 3.3 V board), GND → GND»
about: «İki sinyalin hangisinin önce değiştiği dönüş yönünü verir. Tablo, geçersiz geçişleri atarak titreşimi de temizler.¦Which of the two signals changes first tells the direction. The table ignores impossible changes, which also removes bounce.»
try: «Simülatörde D2 ve D3 kutularına sırayla tıkla: 2, 3, 2, 3. Sonra sırayı ters çevir.¦In the simulator click D2 and D3 in turn: 2, 3, 2, 3. Then the other way round.»
---
const int A = 2, B = 3;
// «Eski ve yeni durumdan adım: +1, -1 ya da 0 (geçersiz).¦Step from old and new state: +1, -1 or 0 (not possible).»
const int8_t «ADIM¦STEP»[16] = {0, -1, 1, 0, 1, 0, 0, -1, -1, 0, 0, 1, 0, 1, -1, 0};

uint8_t «durum¦state»;
int «sayac¦counter» = 0;

uint8_t «oku¦read2»() {
  return (digitalRead(A) << 1) | digitalRead(B);
}

void setup() {
  pinMode(A, INPUT_PULLUP);
  pinMode(B, INPUT_PULLUP);
  Serial.begin(115200);
  «durum¦state» = «oku¦read2»();
}

void loop() {
  uint8_t «yeni¦next» = «oku¦read2»();
  if («yeni¦next» == «durum¦state») return;
  int8_t d = «ADIM¦STEP»[(«durum¦state» << 2) | «yeni¦next»];
  «durum¦state» = «yeni¦next»;
  if (d) {
    «sayac¦counter» += d;
    Serial.println(«sayac¦counter» / 4);  // «Çoğu enkoder her tıkta 4 adım verir.¦Most encoders give 4 steps per click.»
  }
}
