name: «Every_Sahte_Alarm_Isigi¦Every_Dummy_Alarm_Light»
title: «Nano Every: İşlemci uyurken yanıp sönen sahte alarm ışığı¦Nano Every: Dummy alarm light that flashes while the processor sleeps»
cat: families
boards: megaavr
parts: «Işık direnci (LDR), 10 kΩ direnç; istersen LED ve 220 Ω direnç¦Light-dependent resistor (LDR), 10 kΩ resistor; optionally an LED and 220 Ω resistor»
wiring: «5V → LDR → A0 → 10 kΩ → GND. Işık pin 13'te: Nano Every'nin kendi LED'i; Uno WiFi Rev2'de pin 13 → 220 Ω → LED → GND¦5V → LDR → A0 → 10 kΩ → GND. The light is on pin 13: the Nano Every has an LED there; on a Uno WiFi Rev2 connect pin 13 → 220 Ω → LED → GND»
about: «Kapıdaki kırmızı ışık hırsızı caydırır, ama pili aylarca dayanmalıdır. Burada saat birimi 1 Hz'lik ve 2 Hz'lik iki sinyal üretir, mantık birimi (CCL) ikisini VE ile birleştirip kısa bir çakış yapar, olay sistemi onu pine taşır. İşlemci uyur ve yalnız 8 saniyede bir uyanıp ortalığın karanlık olup olmadığına bakar. Karttaki USB çipi ve güç LED'i uykuda da akım çeker; aylarca süren pil için çıplak ATmega4809 gerekir.¦A red light at the door puts burglars off, but its battery should last for months. Here the clock unit makes two signals of 1 Hz and 2 Hz, the logic unit (CCL) combines them with AND into a short flash, and the event system carries it to the pin. The processor sleeps and only wakes every 8 seconds to see whether it is dark. The USB chip and the power LED of the board go on drawing current; for months on a battery you need the bare ATmega4809.»
try: «LDR'yi elinle kapat: en çok 8 saniye sonra ışık çakmaya başlar. TRUTH2 değerini 0x0E yap (VEYA): ışık uzun yanar, kısa söner.¦Cover the LDR with your hand: after 8 seconds at most the light starts flashing. Set TRUTH2 to 0x0E (OR): it is then on for long and off for short.»
---
#include <avr/sleep.h>

const int «KARANLIK¦DARK» = 300, «AYDINLIK¦BRIGHT» = 400;  // «0-1023; iki sınır alacakaranlıkta gidip gelmeyi önler.¦0-1023; two limits avoid switching to and fro at dusk.»

ISR(RTC_PIT_vect) {
  RTC.PITINTFLAGS = RTC_PI_bm;  // «Yalnız uyandırır.¦Only wakes the processor.»
}

void «zinciriKur¦buildChain»() {
  // «Saat birimi: içteki 1024 Hz'lik osilatör, uykuda da çalışır.¦Clock unit: the internal 1024 Hz oscillator, which also runs during sleep.»
  while (RTC.PITSTATUS & RTC_CTRLBUSY_bm) {}
  RTC.CLKSEL = RTC_CLKSEL_INT1K_gc;
  RTC.PITINTCTRL = RTC_PI_bm;
  RTC.PITCTRLA = RTC_PERIOD_CYC8192_gc | RTC_PITEN_bm;  // «8192 / 1024 = 8 saniyede bir kesme¦An interrupt every 8192 / 1024 = 8 seconds»

  // «Çift ve tek kanallarda bölme oranları farklıdır.¦Even and odd channels have different dividers.»
  EVSYS.CHANNEL0 = EVSYS_GENERATOR_RTC_PIT3_gc;  // 1024 / 1024 = 1 Hz
  EVSYS.CHANNEL1 = EVSYS_GENERATOR_RTC_PIT0_gc;  // 1024 / 512 = 2 Hz
  EVSYS.USERCCLLUT2A = EVSYS_CHANNEL_CHANNEL0_gc;
  EVSYS.USERCCLLUT2B = EVSYS_CHANNEL_CHANNEL1_gc;

  CCL.TRUTH2 = 0x08;  // «Yalnız ikisi birden 1 iken: saniyenin dörtte biri¦Only while both are 1: a quarter of each second»
  CCL.LUT2CTRLB = CCL_INSEL0_EVENTA_gc | CCL_INSEL1_EVENTB_gc;
  CCL.LUT2CTRLC = CCL_INSEL2_MASK_gc;
  CCL.LUT2CTRLA = CCL_ENABLE_bm;
  CCL.CTRLA = CCL_RUNSTDBY_bm | CCL_ENABLE_bm;

  EVSYS.CHANNEL2 = EVSYS_GENERATOR_CCL_LUT2_gc;  // «Mantık biriminin çıkışı¦Output of the logic unit»
}

void «isik¦flash»(bool «acik¦on») {
  EVSYS.USEREVOUTE = «acik¦on» ? EVSYS_CHANNEL_CHANNEL2_gc : EVSYS_CHANNEL_OFF_gc;  // «EVOUTE: PE2, iki kartta da pin 13¦EVOUTE: PE2, pin 13 on both boards»
}

void setup() {
  Serial.begin(115200);
  pinMode(13, OUTPUT);
  «zinciriKur¦buildChain»();
  set_sleep_mode(SLEEP_MODE_STANDBY);
}

void loop() {
  static bool «gece¦night» = false;
  int x = analogRead(A0);
  if (x < «KARANLIK¦DARK») «gece¦night» = true;
  if (x > «AYDINLIK¦BRIGHT») «gece¦night» = false;
  «isik¦flash»(«gece¦night»);
  Serial.print("«isik¦light»:");
  Serial.print(x);
  Serial.println(«gece¦night» ? " «gece¦night»" : " «gunduz¦day»");
  Serial.flush();
  ADC0.CTRLA &= ~ADC_ENABLE_bm;  // «ADC uykuda akım çekmesin.¦Keep the ADC from using current during sleep.»
  sleep_mode();
  ADC0.CTRLA |= ADC_ENABLE_bm;
}
