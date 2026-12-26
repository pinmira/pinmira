name: «Dusuk_Guc¦Low_Power»
title: «Pille uzun çalışma (uyku)¦Run long on batteries (sleep)»
cat: design
boards: uno
about: «Çip iki ölçüm arasında uyur. Kart üstündeki LED ve USB çipi yine akım çeker; en düşük tüketim için çıplak çip gerekir.¦The chip sleeps between two measurements. The LED and USB chip of the board still use current; the lowest use needs a bare chip.»
try: «Uyku sayısını 1 yapıp daha sık ölçüm al.¦Set the number of sleeps to 1 for more measurements.»
---
#include <avr/sleep.h>
#include <avr/wdt.h>

ISR(WDT_vect) {}  // «Yalnız uyandırır.¦Only wakes the chip.»

void «uyu¦sleep8s»() {
  ADCSRA &= ~_BV(ADEN);  // «ADC açık kalırsa akım çeker.¦The ADC uses current while it is on.»
  noInterrupts();
  MCUSR &= ~_BV(WDRF);
  WDTCSR = _BV(WDCE) | _BV(WDE);
  WDTCSR = _BV(WDIE) | _BV(WDP3) | _BV(WDP0);  // «8 saniye, yalnız kesme¦8 seconds, interrupt only»
  wdt_reset();
  set_sleep_mode(SLEEP_MODE_PWR_DOWN);
  sleep_enable();
  interrupts();
  sleep_cpu();
  sleep_disable();
  wdt_disable();
  ADCSRA |= _BV(ADEN);
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  Serial.println(analogRead(A0));
  Serial.flush();  // «Uyumadan önce son baytın çıkmasını bekle.¦Let the last byte leave before sleeping.»
  for (int i = 0; i < 2; i++) «uyu¦sleep8s»();
}
