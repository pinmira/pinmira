name: «PIO_Tam_Darbe¦PIO_Exact_Pulses»
title: «PIO: işlemciye yük olmadan tam N darbe¦PIO: exactly N pulses without the processor»
cat: pico
boards: pico
parts: «LED ve 220 Ω direnç, ya da adım motoru sürücüsünün STEP girişi¦LED and 220 Ω resistor, or the STEP input of a stepper driver»
wiring: «Pin 15 → direnç → LED → GND¦Pin 15 → resistor → LED → GND»
about: «PIO, pinleri tek başına süren küçük bir işlemcidir ve yalnız dokuz komut bilir. Buradaki altı komutluk program kuyruktan bir sayı alır ve tam o kadar darbe üretir; adım motorunda her darbe bir adımdır. Bir kesme darbeleri sayar ve sonucu doğrular.¦A PIO is a tiny processor that drives pins by itself and knows only nine instructions. The program here has six: it takes a number from a queue and makes exactly that many pulses, and with a stepper every pulse is one step. An interrupt counts the pulses to check the result.»
try: «HIZ değerini 20000 yap: sayı yine tamdır; digitalWrite ile loop() bu sırada başka iş yapamazdı. Simülatörde de sayılar doğru çıkar.¦Set SPEED to 20000: the count is still exact, while digitalWrite would leave loop() no time for anything else. The counts are right in the simulator too.»
---
#include <hardware/clocks.h>
#include <hardware/pio.h>

const uint «CIKIS¦OUT_PIN» = 15;
const float «HIZ¦SPEED» = 500;  // «Saniyede darbe¦Pulses per second»
const PIO pio = pio0;
uint sm;
volatile uint32_t «sayilan¦counted» = 0;

void «say¦count»() {
  «sayilan¦counted» = «sayilan¦counted» + 1;
}

void «pioKur¦startPio»() {
  // «Köşeli ayraçtaki sayı fazladan bekleme çevrimidir. Bir darbe tam 32 çevrim: 16 yukarıda, 16 aşağıda.¦The number in brackets is extra waiting cycles. One pulse takes 32 cycles: 16 high and 16 low.»
  static const uint16_t «komutlar¦code»[] = {
    (uint16_t)pio_encode_pull(false, true),                             // 0: pull block      «sayıyı bekle¦wait for a number»
    (uint16_t)pio_encode_mov(pio_x, pio_osr),                           // 1: mov x, osr      «sayacı kur¦load the counter»
    (uint16_t)pio_encode_jmp(5),                                        // 2: jmp 5
    (uint16_t)(pio_encode_set(pio_pins, 1) | pio_encode_delay(15)),     // 3: set pins, 1 [15]
    (uint16_t)(pio_encode_set(pio_pins, 0) | pio_encode_delay(14)),     // 4: set pins, 0 [14]
    (uint16_t)pio_encode_jmp_x_dec(3),                                  // 5: jmp x--, 3      «sayaç bitmediyse 3'e¦back to 3 while there is some left»
  };
  pio_program_t program = {};
  program.instructions = «komutlar¦code»;
  program.length = 6;
  program.origin = -1;  // «Belleğin neresine sığarsa¦Wherever there is room»

  sm = pio_claim_unused_sm(pio, true);
  uint «yer¦start» = pio_add_program(pio, &program);
  pio_gpio_init(pio, «CIKIS¦OUT_PIN»);
  pio_sm_set_consecutive_pindirs(pio, sm, «CIKIS¦OUT_PIN», 1, true);
  pio_sm_config c = pio_get_default_sm_config();
  sm_config_set_wrap(&c, «yer¦start», «yer¦start» + 5);  // «Son komuttan sonra başa dön.¦After the last instruction go back to the first.»
  sm_config_set_set_pins(&c, «CIKIS¦OUT_PIN», 1);
  sm_config_set_clkdiv(&c, clock_get_hz(clk_sys) / («HIZ¦SPEED» * 32));
  pio_sm_init(pio, sm, «yer¦start», &c);
  pio_sm_set_enabled(pio, sm, true);
}

void setup() {
  Serial.begin(115200);
  «pioKur¦startPio»();
  attachInterrupt(digitalPinToInterrupt(«CIKIS¦OUT_PIN»), «say¦count», RISING);  // «Çıkış pini aynı anda okunabilir.¦An output pin can be read at the same time.»
}

void loop() {
  static const uint32_t «ISTEKLER¦REQUESTS»[] = {1, 50, 400};
  for (uint32_t n : «ISTEKLER¦REQUESTS») {
    «sayilan¦counted» = 0;
    pio_sm_put_blocking(pio, sm, n);  // «İşin tamamı bu kadar; gerisini PIO yapar.¦That is all; the PIO does the rest.»
    delay(n * 1000 / «HIZ¦SPEED» + 100);
    Serial.printf("«istenen %lu, uretilen %lu¦asked for %lu, made %lu»\n", (unsigned long)n, (unsigned long)«sayilan¦counted»);
  }
  delay(1000);
}
