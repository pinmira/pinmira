name: «STM32_Metronom¦STM32_Metronome»
title: «STM32: Programdan etkilenmeyen metronom¦STM32: A metronome that nothing can disturb»
cat: families
boards: stm32
parts: «Pasif buzzer, 220 Ω direnç¦Passive buzzer, 220 Ω resistor»
wiring: «PA6 → 220 Ω → buzzer → GND¦PA6 → 220 Ω → buzzer → GND»
about: «STM32'de çok sayıda bağımsız zamanlayıcı vardır. Burada TIM2 vuruşların zamanını tutar ve bip sesini 30 ms sonra keser, TIM3 sesi üretir. loop() bilerek oyalanır, vuruşlar yine de şaşmaz.¦An STM32 has many timers that work independently. Here TIM2 keeps the beat and ends each beep after 30 ms, while TIM3 makes the sound. loop() dawdles on purpose, yet the beat stays exact.»
try: «Monitörden 40 ile 240 arasında bir tempo gönder. Sonra loop() içindeki süreyi 5000 yap: ekran yavaşlar, vuruşlar değişmez.¦Send a tempo between 40 and 240 from the monitor. Then raise the time in loop() to 5000: the screen gets slow, the beat does not change.»
---
#if !defined(TIM2) || !defined(TIM3) || defined(STM32WBAxx)
#error «Bu cipte bu ornegin zamanlayicilari ya da pinleri yok; baska bir STM32 sec.¦This chip lacks the timers or pins of this example; choose another STM32.»
#endif

HardwareTimer «vurus¦beat», «ses¦sound»;
volatile uint32_t «sayi¦count» = 0;

// «Taşma kesmesi: yeni vuruş. Her dördüncüsü daha tizdir.¦Overflow interrupt: a new beat. Every fourth one is higher»
void «vurusBasi¦beatStart»() {
  «ses¦sound».setOverflow(«sayi¦count» % 4 == 0 ? 1760 : 880, HERTZ_FORMAT);
  «ses¦sound».setCaptureCompare(1, 50, PERCENT_COMPARE_FORMAT);
  «sayi¦count» = «sayi¦count» + 1;
}
// «Karşılaştırma kesmesi: vuruştan 30 ms sonra sus.¦Compare interrupt: silence 30 ms after the beat.»
void «vurusSonu¦beatEnd»() {
  «ses¦sound».setCaptureCompare(1, 0, PERCENT_COMPARE_FORMAT);
}

void «tempoKur¦setTempo»(uint32_t «dakikada¦perMinute») {
  «vurus¦beat».setOverflow(60000000UL / «dakikada¦perMinute», MICROSEC_FORMAT);
  «vurus¦beat».setCaptureCompare(1, 30000, MICROSEC_COMPARE_FORMAT);
  Serial.printf("tempo %lu\n", (unsigned long)«dakikada¦perMinute»);
}

void setup() {
  Serial.begin(115200);
  «ses¦sound».setup(TIM3);
  «ses¦sound».setMode(1, TIMER_OUTPUT_COMPARE_PWM1, PA6);  // «PA6, TIM3'ün 1. kanalıdır.¦PA6 is channel 1 of TIM3.»
  «ses¦sound».setCaptureCompare(1, 0, PERCENT_COMPARE_FORMAT);
  «ses¦sound».resume();

  «vurus¦beat».setup(TIM2);
  «vurus¦beat».setMode(1, TIMER_OUTPUT_DISABLED);  // «Kanal yalnız kesme üretir, pin kullanmaz.¦The channel only makes an interrupt and uses no pin.»
  «vurus¦beat».attachInterrupt(«vurusBasi¦beatStart»);
  «vurus¦beat».attachInterrupt(1, «vurusSonu¦beatEnd»);
  «tempoKur¦setTempo»(100);
  «vurus¦beat».resume();
}

void loop() {
  if (Serial.available()) {
    long t = Serial.parseInt();
    if (t >= 40 && t <= 240) «tempoKur¦setTempo»(t);  // «Yeni süre, çalan vuruş bitince geçerli olur.¦The new time applies when the current beat is over.»
  }
  uint32_t n = «sayi¦count»;
  if (n > 0) Serial.printf("«olcu¦bar» %lu, «vurus¦beat» %lu\n", (unsigned long)((n - 1) / 4 + 1), (unsigned long)((n - 1) % 4 + 1));
  delay(random(100, 900));  // «Oyalanan bir program¦A program that dawdles»
}
