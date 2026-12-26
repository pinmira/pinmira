name: «Halka_Tampon¦Ring_Buffer»
title: «Halka tampon: kesmeden veri al¦Ring buffer: data from an interrupt»
cat: design
boards: uno,mega
about: «Zamanlayıcı kesmesi saniyede 1000 ölçüm alır ve bir halkaya koyar; loop() boş kaldıkça okur. Kısa gecikmelerde ölçüm kaybolmaz.¦A timer interrupt takes 1000 samples a second and puts them into a ring; loop() reads them when it has time. Short delays lose nothing.»
try: «delay(20) değerini 80 yap: 64 yerlik halka dolar ve kayıp sayılır.¦Change delay(20) to 80: the ring of 64 fills up and losses are counted.»
---
const byte N = 64;  // «2'nin kuvveti olunca kalan hesabı & ile yapılır.¦With a power of 2 the remainder is a simple &.»
volatile int «halka¦ring»[N];
volatile byte «yaz¦head» = 0, «oku¦tail» = 0;
volatile unsigned int «kayip¦lost» = 0;

ISR(TIMER2_COMPA_vect) {
  byte «sonraki¦next» = («yaz¦head» + 1) & (N - 1);
  if («sonraki¦next» == «oku¦tail») {
    «kayip¦lost»++;
  } else {
    «halka¦ring»[«yaz¦head»] = ADC;  // «Önceki ölçümün sonucu¦Result of the last conversion»
    «yaz¦head» = «sonraki¦next»;
  }
  ADCSRA |= _BV(ADSC);  // «Yeni ölçümü başlat, bekleme.¦Start the next one, do not wait.»
}

void setup() {
  Serial.begin(115200);
  analogRead(A0);  // «A0 kanalını seçer.¦Selects channel A0.»
  noInterrupts();
  TCCR2A = _BV(WGM21);
  TCCR2B = _BV(CS22);  // «16 MHz / 64 / 250 = 1000 Hz¦16 MHz / 64 / 250 = 1000 Hz»
  OCR2A = 249;
  TIMSK2 = _BV(OCIE2A);
  interrupts();
}

void loop() {
  static long «toplam¦sum» = 0;
  static int n = 0;
  while («oku¦tail» != «yaz¦head») {
    «toplam¦sum» += «halka¦ring»[«oku¦tail»];
    «oku¦tail» = («oku¦tail» + 1) & (N - 1);
    if (++n == 1000) {
      noInterrupts();
      unsigned int k = «kayip¦lost»;
      interrupts();
      Serial.print("«ortalama¦mean»:");
      Serial.print(«toplam¦sum» / 1000.0);
      Serial.print(" «kayip¦lost»:");
      Serial.println(k);
      «toplam¦sum» = 0;
      n = 0;
    }
  }
  delay(20);
}
