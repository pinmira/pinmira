name: «Bos_RAM¦Free_RAM»
title: «Çalışırken boş RAM'i ölç¦Measure free RAM while running»
cat: memory
boards: avr
about: «Yığın ile öbek arasındaki boşluğu ölçer. Bu sayı gittikçe küçülüyorsa program belleği geri vermiyordur ve sonunda kilitlenir.¦Measures the gap between stack and heap. If the number keeps falling, the program does not give memory back and will lock up in the end.»
try: «Sızıntı satırındaki free(p) çağrısını sil ve sayının düşüşünü grafikten izle.¦Delete the call free(p) and watch the number fall in the plot.»
---
extern char *__brkval;
extern char __heap_start;

int «bosRam¦freeRam»() {
  char «tepe¦top»;
  return &«tepe¦top» - (__brkval ? __brkval : &__heap_start);
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  char *p = (char *)malloc(20);
  if (p) snprintf(p, 20, "%lu", millis());
  free(p);
  Serial.print("«bos¦free»:");
  Serial.println(«bosRam¦freeRam»());
  delay(200);
}
