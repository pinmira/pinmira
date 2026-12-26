name: «FreeRTOS_Kuyruk¦FreeRTOS_Queue»
title: «İki görev ve bir kuyruk (FreeRTOS)¦Two tasks and a queue (FreeRTOS)»
cat: network
boards: esp32
about: «ESP32'nin içinde küçük bir işletim sistemi çalışır. Bir görev tam 100 ms'de bir ölçer, öteki sonuçları işler ve arada bilerek oyalanır. Kuyruk ikisini ayırır: yavaş olan, hızlı olanı geciktirmez.¦A small operating system runs inside the ESP32. One task measures exactly every 100 ms, the other works on the results and dawdles now and then on purpose. The queue keeps them apart: the slow one does not hold up the fast one.»
try: «delay(700) değerini 3000 yap: 16 yerlik kuyruk dolar ve kayıp sayılır. Görevler arasında kuyruk yerine ortak değişken kullanırsan bu kayıpları hiç göremezsin.¦Change delay(700) to 3000: the queue of 16 fills up and losses are counted. With a shared variable instead of a queue you would never notice them.»
---
struct «Olcum¦Reading» {
  uint32_t ms;
  uint16_t «deger¦value»;
};
QueueHandle_t «kuyruk¦queue»;
volatile uint32_t «kayip¦lost» = 0;  // «Yalnız ölçen görev yazar.¦Only the measuring task writes it.»

void «olc¦measure»(void *) {
  TickType_t «uyanis¦wake» = xTaskGetTickCount();
  for (;;) {
    «Olcum¦Reading» o = {(uint32_t)millis(), analogRead(A0)};
    // «0: yer yoksa bekleme. Ölçüm zamanı şaşmasın, kayıp sayılsın.¦0: do not wait for room. Keep the timing and count the loss.»
    if (xQueueSend(«kuyruk¦queue», &o, 0) != pdTRUE) «kayip¦lost» = «kayip¦lost» + 1;
    vTaskDelayUntil(&«uyanis¦wake», pdMS_TO_TICKS(100));  // «delay(100) her turda biraz kayardı.¦delay(100) would drift a little every round.»
  }
}

void «isle¦process»(void *) {
  «Olcum¦Reading» o;
  uint32_t «toplam¦sum» = 0;
  int n = 0;
  for (;;) {
    // «Veri gelene kadar görev uyur, işlemciyi yormaz.¦The task sleeps until data arrives and costs no processor time.»
    if (xQueueReceive(«kuyruk¦queue», &o, pdMS_TO_TICKS(2000)) != pdTRUE) {
      Serial.println("«olcum gelmiyor¦no readings»");
      continue;
    }
    «toplam¦sum» += o.«deger¦value»;
    if (++n < 10) continue;
    Serial.printf("%6lu ms  «ortalama¦mean» %4lu  «kuyrukta¦waiting» %2u  «kayip¦lost» %lu\n", (unsigned long)o.ms, (unsigned long)(«toplam¦sum» / n),
                  (unsigned)uxQueueMessagesWaiting(«kuyruk¦queue»), (unsigned long)«kayip¦lost»);
    «toplam¦sum» = 0;
    n = 0;
    delay(700);  // «Yavaş bir iş: örneğin internete göndermek¦Slow work, such as sending to the internet»
  }
}

void setup() {
  Serial.begin(115200);
  «kuyruk¦queue» = xQueueCreate(16, sizeof(«Olcum¦Reading»));
  // «İşlev, ad, yığın (bayt), parametre, öncelik (büyük olan önce), tutamaç¦Function, name, stack in bytes, parameter, priority (higher goes first), handle»
  bool «tamam¦ok» = «kuyruk¦queue» && xTaskCreate(«olc¦measure», "«olc¦measure»", 3072, nullptr, 3, nullptr) == pdPASS &&
            xTaskCreate(«isle¦process», "«isle¦process»", 4096, nullptr, 1, nullptr) == pdPASS;
  if (!«tamam¦ok») Serial.println("«bellek yetmedi¦out of memory»");
}

void loop() {
  delay(1000);  // «loop() da bir görevdir; burada işi yok.¦loop() is a task too; it has nothing to do here.»
}
