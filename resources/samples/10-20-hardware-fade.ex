name: «Donanimla_Gecis¦Hardware_Fade»
title: «Yumuşak geçişi donanım yapsın (LEDC)¦Let the hardware do the fading (LEDC)»
cat: network
boards: esp32
parts: «LED, 220 Ω direnç¦LED, 220 Ω resistor»
wiring: «Pin 4 → direnç → LED → GND¦Pin 4 → resistor → LED → GND»
about: «Parlaklığı adım adım değiştirmek yerine donanıma “iki saniyede şuraya git” denir. Geçiş 4096 adımla, titremeden yürür ve bitince bir kesme haber verir; işlemci bu sırada başka işlere kalır.¦Instead of changing the brightness step by step, the program tells the hardware “be there in two seconds”. The fade runs through 4096 steps without flicker, and an interrupt reports when it is done; meanwhile the processor is free for other work.»
try: «loop() içine delay(500) koy: geçiş yine pürüzsüzdür. Aynı işi analogWrite ile dene ve farkı gör.¦Put delay(500) into loop(): the fade is just as smooth. Try the same with analogWrite and compare.»
---
const byte LED = 4;
const int «BIT¦BITS» = 12;  // «2^12 = 4096 adım¦2^12 = 4096 steps»
const uint32_t «PARLAK¦BRIGHT» = (1 << «BIT¦BITS») - 1;
volatile bool «bitti¦done» = true;

void IRAM_ATTR «gecisBitti¦fadeDone»() {
  «bitti¦done» = true;  // «Kesme içinde yalnız işaret koy, işi loop() yapsın.¦Only leave a note in the interrupt; loop() does the work.»
}

void setup() {
  Serial.begin(115200);
  if (!ledcAttach(LED, 5000, «BIT¦BITS»)) {  // «5 kHz: göz titremeyi görmez.¦5 kHz: the eye sees no flicker.»
    Serial.println("«bu pinde PWM olmaz¦no PWM on this pin»");
    while (true) delay(1000);
  }
}

void loop() {
  static bool «yukari¦up» = true;
  static uint32_t «tur¦rounds» = 0;
  static unsigned long «son¦last» = 0;
  if («bitti¦done») {
    «bitti¦done» = false;
    ledcFadeWithInterrupt(LED, «yukari¦up» ? 0 : «PARLAK¦BRIGHT», «yukari¦up» ? «PARLAK¦BRIGHT» : 0, 2000, «gecisBitti¦fadeDone»);
    «yukari¦up» = !«yukari¦up»;
  }
  «tur¦rounds»++;
  if (millis() - «son¦last» >= 1000) {  // «İşlemcinin ne kadar boş olduğunu gösterir.¦Shows how free the processor is.»
    «son¦last» = millis();
    Serial.printf("«saniyede %lu tur, parlaklik %lu¦%lu rounds a second, brightness %lu»\n", (unsigned long)«tur¦rounds», (unsigned long)ledcRead(LED));
    «tur¦rounds» = 0;
  }
}
