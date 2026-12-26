name: «ESP32_Bellek_Raporu¦ESP32_Memory_Watch»
title: «ESP32: Bellek raporu ve parçalanma¦ESP32: Memory report and fragmentation»
cat: families
boards: esp32
about: «ESP32'de yüzlerce KB RAM vardır, yine de “100 KB boş” yazarken 60 KB'lik bir istek reddedilebilir: boş yer parça parça dağılmıştır. Program Flash bölümlerini, varsa ek belleği (PSRAM), boş RAM'i ve tek parça olarak alınabilecek en büyük yeri gösterir; sızıntıyı ve parçalanmayı bilerek üretir.¦An ESP32 has hundreds of KB of RAM, yet a request for 60 KB can fail while it says “100 KB free”: the free space is scattered in pieces. The program shows the Flash partitions, the extra memory (PSRAM) if there is any, the free RAM and the largest piece you can get at once, and it causes a leak and fragmentation on purpose.»
try: «p gönder (parçala): boş RAM yüksek kalır, en büyük parça küçülür. s ile her saniye 1 KB sızdır ve en düşük değerin inişini izle. t ile hepsini geri ver.¦Send f (fragment): the free RAM stays high while the largest piece shrinks. With l leak 1 KB every second and watch the lowest value go down. Give everything back with c.»
---
#include "esp_partition.h"

const int N = 200, «PARCA¦PIECE» = 1024;
void *«parcalar¦pieces»[N] = {};
bool «sizdir¦leaking» = false;

void «cipRaporu¦chipReport»() {
  Serial.printf("\n%s, %u «cekirdek¦cores», %lu MHz\n", ESP.getChipModel(), (unsigned)ESP.getChipCores(), (unsigned long)ESP.getCpuFreqMHz());
  Serial.printf("Flash %lu KB, «program¦sketch» %lu KB\n", (unsigned long)ESP.getFlashChipSize() / 1024, (unsigned long)ESP.getSketchSize() / 1024);
  if (ESP.getPsramSize() > 0) Serial.printf("PSRAM %lu KB, «bos¦free» %lu KB\n", (unsigned long)ESP.getPsramSize() / 1024, (unsigned long)ESP.getFreePsram() / 1024);
  else Serial.println("«PSRAM yok ya da Araclar menusunde kapali¦no PSRAM, or it is switched off in the Tools menu»");

  Serial.println("«Flash bolumleri:¦Flash partitions:»");
  // «Yerleşimi Araçlar menüsündeki Partition Scheme belirler.¦The layout comes from Partition Scheme in the Tools menu.»
  esp_partition_iterator_t i = esp_partition_find(ESP_PARTITION_TYPE_ANY, ESP_PARTITION_SUBTYPE_ANY, nullptr);
  while (i) {
    const esp_partition_t *b = esp_partition_get(i);
    Serial.printf("  %-10s 0x%06lx %6lu KB  %s\n", b->label, (unsigned long)b->address, (unsigned long)b->size / 1024, b->type == ESP_PARTITION_TYPE_APP ? "«program¦program»" : "«veri¦data»");
    i = esp_partition_next(i);
  }
}

void «parcala¦fragment»() {
  int n = 0;
  for (void *&p : «parcalar¦pieces»)
    if (!p && (p = malloc(«PARCA¦PIECE»))) n++;
  // «Her ikinciyi geri ver: arada 1 KB'lik delikler kalır.¦Give every second one back: holes of 1 KB remain in between.»
  for (int i = 0; i < N; i += 2) {
    free(«parcalar¦pieces»[i]);
    «parcalar¦pieces»[i] = nullptr;
  }
  Serial.printf("«%d parca alindi, yarisi geri verildi¦took %d pieces, gave half of them back»\n", n);
}

void «sizdirBir¦leakOne»() {
  // «Gerçek bir sızıntıda bu adres unutulur; burada saklıyoruz ki geri verebilelim.¦In a real leak this address is forgotten; we keep it so that we can give it back.»
  for (void *&p : «parcalar¦pieces») {
    if (p) continue;
    p = malloc(«PARCA¦PIECE»);
    return;
  }
}

void «temizle¦clearAll»() {
  for (void *&p : «parcalar¦pieces») {
    free(p);
    p = nullptr;
  }
  «sizdir¦leaking» = false;
  Serial.println("«hepsi geri verildi¦everything given back»");
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  «cipRaporu¦chipReport»();
  Serial.println("\n«p: parcala, s: sizdir, t: temizle¦f: fragment, l: leak, c: clear»");
}

void loop() {
  switch (Serial.read()) {
    case '«p¦f»':
      «parcala¦fragment»();
      break;
    case '«s¦l»':
      «sizdir¦leaking» = !«sizdir¦leaking»;
      break;
    case '«t¦c»':
      «temizle¦clearAll»();
      break;
  }
  if («sizdir¦leaking») «sizdirBir¦leakOne»();

  uint32_t «bos¦free_» = ESP.getFreeHeap(), «enBuyuk¦largest» = ESP.getMaxAllocHeap();
  Serial.printf("«bos¦free»:%lu «enBuyukParca¦largestPiece»:%lu «enDusuk¦lowestEver»:%lu\n", (unsigned long)«bos¦free_», (unsigned long)«enBuyuk¦largest», (unsigned long)ESP.getMinFreeHeap());
  delay(1000);
}
