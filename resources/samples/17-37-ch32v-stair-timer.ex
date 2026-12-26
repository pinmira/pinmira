name: «CH32V_Merdiven_Otomatigi¦CH32V_Stair_Timer»
title: «CH32V: Sönmeden önce uyaran merdiven otomatiği (TickTimer)¦CH32V: Staircase timer that warns before it goes off (TickTimer)»
cat: families
boards: ch32v
parts: «Düğme, LED, 330 Ω direnç¦Push button, LED, 330 Ω resistor»
wiring: «PA1 → düğme → GND, PA2 → 330 Ω → LED → GND. CH32V003'te düğme PC1, LED PC2¦PA1 → button → GND, PA2 → 330 Ω → LED → GND. On a CH32V003 the button is on PC1 and the LED on PC2»
about: «CH32V003 birkaç liralık bir RISC-V çipidir: 2 KB RAM ve yalnız iki zamanlayıcı. TickTimer bunları harcamaz; çekirdeğin zaten çalışan 1 ms'lik saatini (SysTick) kullanır ve aynı anda istediğin kadar süre tutar. Burada üç süre birbirini başlatır: ışık, uyarı, sönme.¦The CH32V003 is a RISC-V chip that costs a few cents: 2 KB of RAM and only two timers. TickTimer does not use them up; it works with the 1 ms clock of the core (SysTick), which runs anyway, and keeps as many times as you like at once. Here three times start each other: light, warning, off.»
try: «Işık uyarırken düğmeye bas: süre baştan başlar. Gerçek bir merdiven için YANMA değerini 60000 yap. loop() içine delay(5000) koy: ışık yine zamanında söner, yalnız düğme geç duyulur.¦Press the button during the warning: the time starts again. For a real staircase set LIT_FOR to 60000. Put delay(5000) into loop(): the light still goes off on time, only the button is noticed late.»
---
#include <TickTimer.h>

#ifdef CH32V00x
const uint32_t «DUGME¦BUTTON» = PC1, «ISIK¦LIGHT» = PC2;
#else
const uint32_t «DUGME¦BUTTON» = PA1, «ISIK¦LIGHT» = PA2;
#endif
const uint32_t «YANMA¦LIT_FOR» = 15000, «UYARI¦WARNING» = 5000;  // ms

TickTimer «uyarBasla¦warnStart», «kirpma¦blinking», «bitis¦end»;
volatile bool «yaniyor¦isOn» = false;

void «yaz¦setLight»(bool «acik¦on») {
  «yaniyor¦isOn» = «acik¦on»;
  digitalWrite(«ISIK¦LIGHT», «acik¦on» ? HIGH : LOW);
}

// «Bu üç işlev SysTick kesmesinde çalışır: kısa tut, Serial kullanma.¦These three functions run in the SysTick interrupt: keep them short, no Serial.»
void «kirp¦blink»() {
  «yaz¦setLight»(!«yaniyor¦isOn»);
}
void «sondur¦lightOff»() {
  «kirpma¦blinking».stop();
  «yaz¦setLight»(false);
}
void «uyar¦warn»() {
  «kirpma¦blinking».every(250, «kirp¦blink»);
  «bitis¦end».after(«UYARI¦WARNING», «sondur¦lightOff»);
}

void «yak¦lightOn»() {
  «uyarBasla¦warnStart».stop();  // «Önce bu: yoksa tam şimdi uyarıyı başlatabilir.¦This one first: it might start the warning right now.»
  «kirpma¦blinking».stop();
  «bitis¦end».stop();
  «yaz¦setLight»(true);
  «uyarBasla¦warnStart».after(«YANMA¦LIT_FOR» - «UYARI¦WARNING», «uyar¦warn»);
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(«ISIK¦LIGHT», OUTPUT);
  Serial.println("«hazir¦ready»");
}

void loop() {
  static bool «onceki¦last» = false;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«onceki¦last») {
    «yak¦lightOn»();
    Serial.println("«isik acik¦light on»");
  }
  «onceki¦last» = «basili¦pressed»;
  delay(20);
}
