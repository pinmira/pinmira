name: «NRF52_Kendi_Yanan_Mum¦NRF52_Candle_By_Itself»
title: «nRF52: Program dururken titreyen mum (PWM ve EasyDMA)¦nRF52: A candle that flickers while the program stands still (PWM and EasyDMA)»
cat: families
boards: nrf52
about: «Öteki kartlarda her parlaklık değişimi için program çalışmalıdır. nRF52'nin PWM birimi ise parlaklık tablosunu bellekten kendisi okur (EasyDMA), sıradaki değeri zamanında çıkışa verir ve sonunda başa döner. Program tabloyu bir kez hazırlar, sonra loop() tamamen durur; mum yanmaya devam eder.¦On other boards the program must run for every change of brightness. The PWM unit of the nRF52 reads a table of brightness values from memory by itself (EasyDMA), puts out the next value in time and starts again at the end. The program prepares the table once, then loop() stops completely; the candle goes on burning.»
try: «ESINTI değerini 0 yap: alev sakinleşir. SURE değerini 10 ms yap ve titremenin hızlandığını gör. Işığı bir kâğıt fenerin içine koy.¦Set DRAUGHT to 0: the flame gets calm. Set STEP_MS to 10 and see it flicker faster. Put the light inside a paper lantern.»
---
#ifdef USE_TINYUSB
#include <Adafruit_TinyUSB.h>  // «USB'li kartlarda Serial bu kitaplıktadır.¦On boards with USB, Serial is in this library.»
#endif

const int N = 500, «TEPE¦TOP» = 1000;    // «500 değer; PWM 1 MHz / 1000 = 1 kHz¦500 values; PWM 1 MHz / 1000 = 1 kHz»
const int «SURE¦STEP_MS» = 40;           // «Bir değer kaç ms kalsın? 500 × 40 ms = 20 saniyelik döngü¦How many ms each value stays; 500 × 40 ms = a loop of 20 seconds»
const int «ESINTI¦DRAUGHT» = 4;          // «0-10¦0-10»
uint16_t «alev¦flame»[N];                // «Donanım buradan okur; RAM'de ve kalıcı olmalı.¦The hardware reads from here; it must be in RAM and stay there.»

void «aleviHazirla¦prepareFlame»() {
  float «isik¦light» = 0.8;
  for (int i = 0; i < N; i++) {
    «isik¦light» += (0.8f - «isik¦light») * 0.15f + random(-100, 101) / 1000.0f;  // «Kararlı parlaklığa döner, küçük titremeler¦Drifts back to a steady light, with small flickers»
    if (random(1000) < «ESINTI¦DRAUGHT» * 5) «isik¦light» *= 0.4f;             // «Arada bir esinti¦A draught now and then»
    «isik¦light» = constrain(«isik¦light», 0.05f, 1.0f);
    uint16_t v = «isik¦light» * «isik¦light» * «TEPE¦TOP»;  // «Kare: göz parlaklığı doğrusal görmez.¦Squared: the eye does not see brightness in a straight line.»
#if LED_STATE_ON
    v |= 0x8000;  // «En üst bit çıkışın yönüdür: 1 iken önce yüksek.¦The top bit is the direction of the output: with 1 it starts high.»
#endif
    «alev¦flame»[i] = v;
  }
}

void «baslat¦start»(NRF_PWM_Type *pwm, int pin) {
  pinMode(pin, OUTPUT);
  pwm->PSEL.OUT[0] = g_ADigitalPinMap[pin];  // «Arduino pin adından çipin pin numarasına¦From the Arduino pin to the pin number of the chip»
  pwm->ENABLE = 1;
  pwm->PRESCALER = PWM_PRESCALER_PRESCALER_DIV_16;  // 16 MHz / 16
  pwm->COUNTERTOP = «TEPE¦TOP»;
  pwm->DECODER = PWM_DECODER_LOAD_Common;
  pwm->LOOP = 1;
  // «Birim 0. ve 1. diziyi sırayla çalar; ikisi de aynı tablodur. Bitince kısayol onu yeniden başlatır.¦The unit plays sequence 0, then 1; both are the same table. At the end a shortcut starts it again.»
  for (int i = 0; i < 2; i++) {
    pwm->SEQ[i].PTR = (uint32_t)«alev¦flame»;
    pwm->SEQ[i].CNT = N;
    pwm->SEQ[i].REFRESH = «SURE¦STEP_MS» - 1;  // «1 ms'lik dalgayı kaç kez daha yinele?¦Repeat the wave of 1 ms this many more times»
    pwm->SEQ[i].ENDDELAY = 0;
  }
  pwm->SHORTS = PWM_SHORTS_LOOPSDONE_SEQSTART0_Msk;
  pwm->TASKS_SEQSTART[0] = 1;
}

void setup() {
  Serial.begin(115200);
  randomSeed(analogRead(A0));
  «aleviHazirla¦prepareFlame»();
  «baslat¦start»(NRF_PWM2, LED_BUILTIN);  // «analogWrite() önce PWM0'ı, sonra PWM1'i kullanır; 2 boştur.¦analogWrite() uses PWM0 first, then PWM1; 2 is free.»
  delay(2000);
  Serial.println("«loop() duruyor, mum yanmaya devam ediyor¦loop() stops, the candle goes on burning»");
  Serial.flush();
  suspendLoop();
}

void loop() {}  // «Bir daha çağrılmaz.¦Never called again.»
