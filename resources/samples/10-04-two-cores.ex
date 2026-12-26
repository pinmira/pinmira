name: «Iki_Cekirdek¦Two_Cores»
title: «İki çekirdeği birlikte kullan¦Use both cores»
cat: pico
boards: pico
about: «Pico'nun iki çekirdeği vardır. Biri ağır hesabı yaparken diğeri LED'i hiç takılmadan yürütür; sonuç güvenli bir kuyrukla aktarılır.¦The Pico has two cores. One does heavy work while the other blinks the LED without a hitch; the result goes through a safe queue.»
try: «Hesabı loop() içine taşı ve LED'in takıldığını gör. Simülatör yalnız ilk çekirdeği çalıştırır; bunun için gerçek kart gerekir.¦Move the work into loop() and see the LED stutter. The simulator runs only the first core, so this needs a real board.»
---
void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {  // «1. çekirdek¦first core»
  digitalWrite(LED_BUILTIN, (millis() / 100) % 2);
  if (rp2040.fifo.available()) {
    Serial.print("«asal sayi¦prime number»: ");
    Serial.println(rp2040.fifo.pop());
  }
}

void loop1() {  // «2. çekirdek¦second core»
  static uint32_t n = 100000001;
  bool «asal¦prime» = true;
  for (uint32_t d = 3; d * d <= n && «asal¦prime»; d += 2) «asal¦prime» = n % d;
  if («asal¦prime») rp2040.fifo.push(n);
  n += 2;
}
