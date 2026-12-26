name: «Duzenli_Zamanlayici¦Repeating_Timer»
title: «Saat gibi düzenli kesme¦An interrupt as regular as a clock»
cat: pico
boards: pico
about: «Pico'nun zamanlayıcısı bir işlevi tam 500 µs'de bir çağırır. loop() bilerek rastgele oyalanır, ama sayı şaşmaz. Program ayrıca her çağrının ne kadar geciktiğini ölçer.¦The timer of the Pico calls a function exactly every 500 µs. loop() dawdles for random times on purpose, yet the count stays right. The program also measures how late each call was.»
try: «-500 yerine 500 yaz: süre artık bir çağrının bitişinden ötekinin başına sayılır ve sayı yavaş yavaş geri kalır.¦Write 500 instead of -500: the time then runs from the end of one call to the start of the next, and the count slowly falls behind.»
---
#include <pico/time.h>

const int64_t «ARALIK¦PERIOD» = -500;  // «µs; eksi: başlangıçtan başlangıca¦µs; negative: from start to start»
repeating_timer_t «zamanlayici¦timer»;
volatile uint32_t «sayi¦ticks» = 0, «enGec¦latest» = 0;
uint32_t «bas¦started»;

// «Kesme içinde çalışır: kısa olmalı, Serial kullanmamalı. true: çağırmaya devam et.¦Runs inside an interrupt: keep it short, no Serial. true: keep calling.»
bool «tik¦tick»(repeating_timer_t *) {
  uint32_t n = «sayi¦ticks» + 1;
  «sayi¦ticks» = n;
  uint32_t «gec¦late» = time_us_32() - «bas¦started» - n * 500;
  if («gec¦late» < 1000000 && «gec¦late» > «enGec¦latest») «enGec¦latest» = «gec¦late»;
  if (n % 1000 == 0) digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));  // «Tam yarım saniye¦Exactly half a second»
  return true;
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  «bas¦started» = time_us_32();
  if (!add_repeating_timer_us(«ARALIK¦PERIOD», «tik¦tick», nullptr, &«zamanlayici¦timer»)) Serial.println("«bos zamanlayici yok¦no free timer»");
}

void loop() {
  delay(random(200, 1200));  // «Oyalanan bir program¦A program that dawdles»
  noInterrupts();
  uint32_t n = «sayi¦ticks», «gec¦late» = «enGec¦latest», «gecen¦passed» = time_us_32() - «bas¦started»;
  «enGec¦latest» = 0;
  interrupts();
  Serial.printf("«sayilan %lu, beklenen %lu, en gec cagri %lu us¦counted %lu, expected %lu, latest call %lu us»\n", (unsigned long)n, (unsigned long)(«gecen¦passed» / 500), (unsigned long)«gec¦late»);
}
