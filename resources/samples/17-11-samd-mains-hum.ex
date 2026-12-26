name: «SAMD_Sebeke_Ugultusu¦SAMD_Mains_Hum»
title: «SAMD21: Şebeken 50 mi, 60 Hz mi? (zamanlayıcı kesmesi)¦SAMD21: Is your mains 50 or 60 Hz? (timer interrupt)»
cat: families
boards: samd21
parts: «20 cm yalıtılmış kablo (anten)¦20 cm insulated wire (antenna)»
wiring: «Kablonun bir ucu A1'e, öbür ucu boşta¦One end of the wire on A1, the other end open»
about: «Boştaki bir pin, evdeki elektrik kablolarının uğultusunu havadan toplar. Frekansı bulmak için ölçümlerin arası tam eşit olmalıdır; loop() bunu sağlayamaz. SAMD21'in TC3 zamanlayıcısı saniyede tam 1000 kesme üretir, kesme bir önceki sonucu alıp yeni ölçümü başlatır.¦An open pin picks up the hum of the mains wiring in the house from the air. To find its frequency the readings must be evenly spaced, which loop() cannot do. Timer TC3 of the SAMD21 makes exactly 1000 interrupts a second; each one takes the last result and starts the next reading.»
try: «Kabloyu bir lamba kordonunun yanına, yalıtımın dışından yaklaştır ve sayının büyüdüğünü gör. Prize ya da açık bir iletkene asla dokundurma. Kartı pille çalışan bir bilgisayara bağlayınca uğultu değişir.¦Bring the wire near the cord of a lamp, outside its insulation, and see the number grow. Never touch a socket or a bare conductor with it. The hum changes when the computer runs on its battery.»
---
const int N = 500, «HIZ¦RATE» = 1000;  // «Yarım saniye: 50 Hz'in 25, 60 Hz'in 30 tam dalgası¦Half a second: 25 whole waves of 50 Hz, 30 of 60 Hz»
volatile uint16_t «olcum¦samples»[N];
volatile int «sayi¦count» = N;  // «N: dizi dolu, kesme bekliyor¦N: the array is full, the interrupt waits»

void TC3_Handler() {
  TC3->COUNT16.INTFLAG.reg = TC_INTFLAG_MC0;
  uint16_t v = ADC->RESULT.reg;  // «Bir önceki kesmede başlatılan ölçüm¦The reading that the last interrupt started»
  ADC->SWTRIG.reg = ADC_SWTRIG_START;
  if («sayi¦count» < N) {
    «olcum¦samples»[«sayi¦count»] = v;
    «sayi¦count» = «sayi¦count» + 1;
  }
}

void «zamanlayiciKur¦startTimer»() {
  GCLK->CLKCTRL.reg = GCLK_CLKCTRL_CLKEN | GCLK_CLKCTRL_GEN_GCLK0 | GCLK_CLKCTRL_ID(GCM_TCC2_TC3);  // 48 MHz
  while (GCLK->STATUS.bit.SYNCBUSY) {}
  TC3->COUNT16.CTRLA.reg = TC_CTRLA_SWRST;
  while (TC3->COUNT16.CTRLA.bit.SWRST) {}
  TC3->COUNT16.CTRLA.reg = TC_CTRLA_MODE_COUNT16 | TC_CTRLA_WAVEGEN_MFRQ | TC_CTRLA_PRESCALER_DIV64;
  TC3->COUNT16.CC[0].reg = 48000000 / 64 / «HIZ¦RATE» - 1;  // «MFRQ: sayaç CC0'da başa döner.¦MFRQ: the counter starts again at CC0.»
  while (TC3->COUNT16.STATUS.bit.SYNCBUSY) {}
  TC3->COUNT16.INTENSET.reg = TC_INTENSET_MC0;
  NVIC_EnableIRQ(TC3_IRQn);
  TC3->COUNT16.CTRLA.reg |= TC_CTRLA_ENABLE;
}

// «Goertzel: dizide bu frekanstan ne kadar var? (Örnek 11-08'de anlatılır.)¦Goertzel: how much of this frequency is in the array? (Explained in example 11-08.)»
float «guc¦strength»(float hz, float «ortalama¦mean») {
  float k = 2 * cosf(TWO_PI * hz / «HIZ¦RATE»), a = 0, b = 0;
  for (int i = 0; i < N; i++) {
    float c = «olcum¦samples»[i] - «ortalama¦mean» + k * a - b;
    b = a;
    a = c;
  }
  return 2 * sqrtf(a * a + b * b - k * a * b) / N;  // «Dalganın yüksekliği, ADC adımı olarak¦Height of the wave in ADC steps»
}

void setup() {
  Serial.begin(115200);
  analogReadResolution(12);
  analogRead(A1);  // «Pini ve kanalı seçer; ADC'yi sonra biz açık tutarız.¦Selects the pin and channel; from now on we keep the ADC on.»
  ADC->CTRLA.bit.ENABLE = 1;
  while (ADC->STATUS.bit.SYNCBUSY) {}
  «zamanlayiciKur¦startTimer»();
}

void loop() {
  «sayi¦count» = 0;
  while («sayi¦count» < N) {}  // «Burada başka iş yapılabilir; ölçüm şaşmaz.¦Other work could be done here; the readings stay on time.»
  float t = 0;
  for (int i = 0; i < N; i++) t += «olcum¦samples»[i];
  float h50 = «guc¦strength»(50, t / N), h60 = «guc¦strength»(60, t / N);

  Serial.print("50Hz:");
  Serial.print(h50, 1);
  Serial.print(" 60Hz:");
  Serial.print(h60, 1);
  if (max(h50, h60) < 5) Serial.println("  «ugultu zayif, kabloyu yaklastir¦weak hum, move the wire closer»");
  else if (max(h50, h60) < 3 * min(h50, h60)) Serial.println("  «belirsiz¦not clear»");
  else Serial.println(h50 > h60 ? "  => 50 Hz" : "  => 60 Hz");
}
