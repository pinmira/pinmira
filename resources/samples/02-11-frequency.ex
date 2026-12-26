name: «Frekans_Olcer¦Frequency_Meter»
title: «Frekans ölçer (kesme ile)¦Frequency meter (with an interrupt)»
cat: digital
boards: avr
parts: «Ölçülecek 0-5 V kare dalga; denemek için tek bir tel¦A 0-5 V square wave to measure; a single wire is enough to try it»
wiring: «Sinyal → pin 2, GND'ler ortak. Denemek için pin 9 → pin 2¦Signal → pin 2, join the GNDs. To try it: pin 9 → pin 2»
about: «Yalnız bir saniyedeki darbeleri saymak düşük frekansta kaba kalır. Burada her darbenin anı da tutulur: iki darbe arasındaki süre bilinince 2 Hz de 2000 Hz kadar doğru ölçülür.¦Only counting the pulses of a second is coarse at low frequencies. Here the moment of the last pulse is kept too: with the exact time between two pulses, 2 Hz is measured as well as 2000 Hz.»
try: «Pin 9'u pin 2'ye bağla, 1000 Hz'i gör ve tone satırındaki sayıyı değiştir. Simülatörde teli “Pinler arası tel” bölümünden bağlarsın.¦Connect pin 9 to pin 2, see the 1000 Hz and change the number in the tone line. In the simulator, connect them under “Wires between pins”.»
---
const int «GIRIS¦INPUT_PIN» = 2, TEST = 9;
volatile unsigned long «darbe¦pulses» = 0, «sonDarbe¦lastPulse» = 0;

void «say¦count»() {
  «darbe¦pulses»++;
  «sonDarbe¦lastPulse» = micros();
}

void setup() {
  Serial.begin(115200);
  pinMode(«GIRIS¦INPUT_PIN», INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(«GIRIS¦INPUT_PIN»), «say¦count», RISING);
  tone(TEST, 1000);  // «Deneme sinyali¦Test signal»
}

void loop() {
  static unsigned long «oncekiDarbe¦pulsesBefore» = 0, «oncekiAn¦timeBefore» = 0;
  delay(500);

  noInterrupts();  // «İkisi aynı darbeye ait olsun.¦Both must belong to the same pulse.»
  unsigned long n = «darbe¦pulses», t = «sonDarbe¦lastPulse»;
  interrupts();

  static float hz = 0;
  if (n != «oncekiDarbe¦pulsesBefore») {
    if («oncekiDarbe¦pulsesBefore» > 0) hz = (n - «oncekiDarbe¦pulsesBefore») * 1000000.0 / (t - «oncekiAn¦timeBefore»);
    «oncekiDarbe¦pulsesBefore» = n;
    «oncekiAn¦timeBefore» = t;
  } else if (micros() - t > 2000000) {
    hz = 0;  // «İki saniyedir darbe yok.¦No pulse for two seconds.»
  }
  Serial.print("Hz:");
  Serial.println(hz, 2);
}
