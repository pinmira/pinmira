name: «Isik_Dalgasi¦Light_Wave»
title: «Sinüs tablosuyla ışık dalgası¦Light wave from a sine table»
cat: analog
boards: avr,pico
parts: «6 LED, 6 adet 220 Ω direnç, potansiyometre¦6 LEDs, 6 resistors of 220 Ω, potentiometer»
wiring: «Pin 3, 5, 6, 9, 10, 11 → direnç → LED → GND, bir sıra hâlinde. Potansiyometrenin ortası → A0, uçları 5V (Pico'da 3V3) ve GND¦Pins 3, 5, 6, 9, 10, 11 → resistor → LED → GND, in a row. Middle of the potentiometer → A0, ends to 5V (3V3 on a Pico) and GND»
about: «Altı LED aynı tabloyu okur, ama her biri birkaç adım ileriden: bu faz farkı, tek tek yanıp sönen ışıkları akan bir dalgaya çevirir. Potansiyometre dalganın hızını belirler.¦All six LEDs read the same table, but each a few steps further along: this phase shift turns lights that only fade into a wave that flows. The knob sets the speed.»
try: «FARK değerini 0 yap: hepsi birlikte yanar. 32 yap: komşular ters çalışır. -8 yap: dalga öbür yöne akar.¦Set SHIFT to 0 and all fade together. Set it to 32 and neighbours work in opposite ways. Set it to -8 and the wave runs the other way.»
---
const int LED[] = {3, 5, 6, 9, 10, 11};
const int N = 64;      // «Tablonun uzunluğu; 2'nin kuvveti olunca başa dönmek & ile olur.¦Length of the table; with a power of 2, going back to the start is a simple &.»
const int «FARK¦SHIFT» = 8;  // «Komşu iki LED'in tablodaki uzaklığı¦Distance in the table between two neighbours»
byte «dalga¦wave»[N];

void setup() {
  for (int p : LED) pinMode(p, OUTPUT);
  Serial.begin(115200);
  for (int i = 0; i < N; i++) {
    float s = (1 + sin(TWO_PI * i / N)) / 2;  // 0 ... 1
    «dalga¦wave»[i] = 255 * s * s;            // «Kare almak, gözün gördüğü geçişi yumuşatır.¦Squaring makes the change look smoother to the eye.»
  }
}

void loop() {
  static unsigned int «konum¦position» = 0;  // «Tablodaki yer, 16'da bir adımla: yavaş hızlarda da akar.¦Place in the table, in sixteenths of a step, so it also flows at low speed.»
  «konum¦position» += 1 + analogRead(A0) / 64;

  for (int i = 0; i < 6; i++) {
    int k = («konum¦position» / 16 + i * «FARK¦SHIFT») & (N - 1);
    analogWrite(LED[i], «dalga¦wave»[k]);
    Serial.print(«dalga¦wave»[k]);
    Serial.print(i < 5 ? ',' : '\n');
  }
  delay(15);
}
