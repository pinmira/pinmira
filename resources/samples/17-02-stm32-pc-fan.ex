name: «STM32_Bilgisayar_Fani¦STM32_PC_Fan»
title: «STM32: Dört telli bilgisayar fanı (25 kHz PWM ve devir ölçümü)¦STM32: Four-wire PC fan (25 kHz PWM and speed)»
cat: families
boards: stm32
parts: «Dört telli 12 V bilgisayar fanı ve beslemesi, BC547 transistör, 1 kΩ ve 10 kΩ direnç¦Four-wire 12 V PC fan and its supply, BC547 transistor, 1 kΩ and 10 kΩ resistor»
wiring: «12 V → fan 2. uç, GND → fan 1. uç. Devir (3. uç) → PA1 ve 10 kΩ → 3.3V. PA8 → 1 kΩ → BC547 B; E → GND; C → PWM (4. uç). Beslemenin ve kartın GND'leri birleşik.¦12 V → fan pin 2, GND → fan pin 1. Speed (pin 3) → PA1 and 10 kΩ → 3.3V. PA8 → 1 kΩ → BC547 B; E → GND; C → PWM (pin 4). Connect the GND of the supply and the board.»
about: «Bu fanlar 25 kHz'lik PWM ister; analogWrite() ise kendiliğinden 1 kHz ile çalışır. HardwareTimer frekansı tam verir. Bir başka zamanlayıcı, devir darbesinin geldiği anı kesmeyi beklemeden kendisi yazar (giriş yakalama). Kart çalışmıyorsa transistör açılmaz ve fan tam hızda döner.¦These fans want a PWM of 25 kHz, but analogWrite() works at 1 kHz unless told otherwise. HardwareTimer gives the exact frequency. Another timer notes the moment of every speed pulse by itself, without waiting for the interrupt (input capture). If the board is off, the transistor stays off and the fan runs at full speed.»
try: «Monitörden 0 ile 100 arasında bir güç gönder ve devrin yavaşça oturduğunu izle. Fanın durmadan dönebildiği en küçük gücü bul.¦Send a power between 0 and 100 from the monitor and watch the speed settle. Find the lowest power at which the fan keeps turning.»
---
#if !defined(TIM1) || !defined(TIM2) || defined(STM32WBAxx)
#error «Bu cipte bu ornegin zamanlayicilari ya da pinleri yok; baska bir STM32 sec.¦This chip lacks the timers or pins of this example; choose another STM32.»
#endif

HardwareTimer fan, «devir¦tacho»;
volatile uint16_t «aralik¦interval» = 0;     // «İki darbe arası, 10 µs'lik adımlarla¦Between two pulses, in steps of 10 µs»
volatile uint32_t «sonDarbe¦lastPulse» = 0;  // ms

void «darbe¦pulse»() {
  static uint16_t «onceki¦last» = 0;
  uint16_t «simdi¦now» = «devir¦tacho».getCaptureCompare(2);  // «Kesme gecikse de değer doğrudur: anı donanım yazdı.¦Right even if the interrupt was late: the hardware wrote it.»
  «aralik¦interval» = «simdi¦now» - «onceki¦last»;             // «Sayaç başa dönse de 16 bitlik fark doğru çıkar.¦The 16-bit difference is right even when the counter wraps.»
  «onceki¦last» = «simdi¦now»;
  «sonDarbe¦lastPulse» = millis();
}

int «dakikadakiDevir¦rpm»() {
  noInterrupts();
  uint16_t a = «aralik¦interval»;
  uint32_t «gecen¦since» = millis() - «sonDarbe¦lastPulse»;
  interrupts();
  if (a == 0 || «gecen¦since» > 500) return 0;  // «Yarım saniyedir darbe yok: fan duruyor.¦No pulse for half a second: the fan stands still.»
  return 60 * 100000L / a / 2;                  // «Fan her turda iki darbe verir.¦The fan gives two pulses per turn.»
}

void setup() {
  Serial.begin(115200);
  fan.setup(TIM1);
  // «PWM2 ters çalışır; transistör de çevirdiği için fan doğru sinyali görür.¦PWM2 is inverted; the transistor inverts again, so the fan sees the right signal.»
  fan.setMode(1, TIMER_OUTPUT_COMPARE_PWM2, PA8);
  fan.setOverflow(25000, HERTZ_FORMAT);
  fan.setCaptureCompare(1, 50, PERCENT_COMPARE_FORMAT);
  fan.resume();

  «devir¦tacho».setup(TIM2);
  «devir¦tacho».setPrescaleFactor(«devir¦tacho».getTimerClkFreq() / 100000);  // «Saniyede 100.000 adım¦100,000 steps per second»
  «devir¦tacho».setOverflow(0x10000);
  «devir¦tacho».setMode(2, TIMER_INPUT_CAPTURE_FALLING, PA1, FILTER_DTS32_N8);  // «Süzgeç çok kısa parazitleri atar.¦The filter drops very short spikes.»
  «devir¦tacho».attachInterrupt(2, «darbe¦pulse»);
  «devir¦tacho».resume();
}

void loop() {
  static int «guc¦power» = 50;
  if (Serial.available()) {
    int g = Serial.parseInt();
    while (Serial.available()) Serial.read();
    «guc¦power» = constrain(g, 0, 100);
    fan.setCaptureCompare(1, «guc¦power», PERCENT_COMPARE_FORMAT);
  }
  Serial.printf("«guc¦power»:%d «devir¦rpm»:%d\n", «guc¦power», «dakikadakiDevir¦rpm»());
  delay(500);
}
