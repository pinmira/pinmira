name: «NRF52_Sicak_Soguk¦NRF52_Hot_and_Cold»
title: «nRF52: Kayıp Bluetooth cihazını bul (sıcak, soğuk)¦nRF52: Find a lost Bluetooth device (hot and cold)»
cat: families
boards: nrf52
about: «Kulaklık, saat ve anahtarlık gibi cihazlar bağlı değilken sürekli ilan yayar. nRF52 yalnız dinleyen (merkez) olarak da çalışır: program gördüğü cihazları sinyal gücüne göre sıralar, seçtiğin birini izler ve yaklaştıkça LED'i hızlı yakıp söndürür. Güç (RSSI) uzaklık değildir; duvar ve gövde de düşürür, bu yüzden değer yumuşatılır.¦Headphones, watches and key finders keep advertising while they are not connected. An nRF52 can also work as a mere listener (central): the program sorts the devices it hears by signal strength, follows the one you choose and blinks the LED faster as you get closer. Strength (RSSI) is not distance; walls and bodies lower it too, so the value is smoothed.»
try: «Listeden bir numara gönder ve kartla odada dolaş. Kartı elinle örtünce sayının düştüğünü gör. 0 göndererek listeye dön. Telefonlar gizlilik için adreslerini birkaç dakikada bir değiştirir ve listede yeni cihaz gibi görünür.¦Send a number from the list and walk around the room with the board. Cover it with your hand and see the value fall. Send 0 to return to the list. Phones change their address every few minutes for privacy and then look like new devices.»
---
#include <bluefruit.h>

struct «Cihaz¦Device» {
  uint8_t «adres¦address»[6];
  char «ad¦name»[21];
  float «guc¦strength»;  // «dBm: -40 çok yakın, -90 uzak¦dBm: -40 very close, -90 far»
  uint32_t «son¦last»;
};
const int N = 24;
«Cihaz¦Device» «cihazlar¦devices»[N];
volatile int «sayi¦count» = 0;
volatile int «izlenen¦followed» = -1;

// «Her ilan için bir kez, ayrı bir görevde çağrılır.¦Called once per advertisement, in a task of its own.»
void «duyuldu¦onHeard»(ble_gap_evt_adv_report_t *«ilan¦report») {
  int i = 0;
  while (i < «sayi¦count» && memcmp(«cihazlar¦devices»[i].«adres¦address», «ilan¦report»->peer_addr.addr, 6) != 0) i++;
  bool «yeni¦isNew» = i == «sayi¦count»;
  if (i == N)  // «Liste dolu: bir dakikadır susan birinin yerini al.¦The list is full: take the place of one that has been silent for a minute.»
    for (i = 0; i < N && (i == «izlenen¦followed» || millis() - «cihazlar¦devices»[i].«son¦last» < 60000); i++) {}
  if («yeni¦isNew» && i < N) {
    memcpy(«cihazlar¦devices»[i].«adres¦address», «ilan¦report»->peer_addr.addr, 6);
    «cihazlar¦devices»[i].«ad¦name»[0] = 0;
    «cihazlar¦devices»[i].«guc¦strength» = «ilan¦report»->rssi;
    if (i == «sayi¦count») «sayi¦count» = i + 1;
  }
  if (i < N) {
    «Cihaz¦Device» &c = «cihazlar¦devices»[i];
    c.«guc¦strength» += («ilan¦report»->rssi - c.«guc¦strength») * 0.2f;
    c.«son¦last» = millis();
    // «Ad her pakette olmaz; tam ya da kısaltılmış gelebilir.¦Not every packet has the name; it may be complete or shortened.»
    static const uint8_t «ADLAR¦NAMES»[] = {BLE_GAP_AD_TYPE_COMPLETE_LOCAL_NAME, BLE_GAP_AD_TYPE_SHORT_LOCAL_NAME};
    uint8_t «ad¦name»[21] = {};
    for (uint8_t «tur¦kind» : «ADLAR¦NAMES») {
      if (!Bluefruit.Scanner.parseReportByType(«ilan¦report», «tur¦kind», «ad¦name», 20)) continue;
      memcpy(c.«ad¦name», «ad¦name», sizeof(«ad¦name»));
      break;
    }
  }
  Bluefruit.Scanner.resume();  // «Bir sonraki ilanı iste.¦Ask for the next one.»
}

void «yaz¦print»(int i) {
  const «Cihaz¦Device» &c = «cihazlar¦devices»[i];
  Serial.printf("%2d  %4d dBm  %02X:%02X:%02X:%02X:%02X:%02X  %s\n", i + 1, (int)c.«guc¦strength», c.«adres¦address»[5], c.«adres¦address»[4], c.«adres¦address»[3], c.«adres¦address»[2], c.«adres¦address»[1], c.«adres¦address»[0], c.«ad¦name»);
}

void «listele¦list»() {
  Serial.println("\n«izlemek icin numara gonder¦send a number to follow it»:");
  for (int «esik¦limit» = 0; «esik¦limit» > -110; «esik¦limit» -= 5)  // «Güçlüden zayıfa, 5 dBm'lik kümelerle¦From strong to weak, in groups of 5 dBm»
    for (int i = 0; i < «sayi¦count»; i++)
      if («cihazlar¦devices»[i].«guc¦strength» <= «esik¦limit» && «cihazlar¦devices»[i].«guc¦strength» > «esik¦limit» - 5 && millis() - «cihazlar¦devices»[i].«son¦last» < 15000) «yaz¦print»(i);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  Bluefruit.begin(0, 1);  // «0 çevre birimi, 1 merkez¦0 peripherals, 1 central»
  Bluefruit.autoConnLed(false);
  Bluefruit.Scanner.setRxCallback(«duyuldu¦onHeard»);
  Bluefruit.Scanner.setIntervalMS(100, 80);  // «100 ms'nin 80'inde dinle.¦Listen for 80 of every 100 ms.»
  Bluefruit.Scanner.useActiveScan(true);     // «Adını da sor.¦Ask for the name as well.»
  Bluefruit.Scanner.start(0);
}

void loop() {
  if (Serial.available()) {
    int n = Serial.parseInt();
    while (Serial.available()) Serial.read();
    «izlenen¦followed» = n >= 1 && n <= «sayi¦count» ? n - 1 : -1;
  }
  if («izlenen¦followed» < 0) {
    «listele¦list»();
    delay(3000);
    return;
  }
  const «Cihaz¦Device» &c = «cihazlar¦devices»[«izlenen¦followed»];
  if (millis() - c.«son¦last» > 5000) {
    Serial.println("«duyulmuyor¦not heard»");
    delay(1000);
    return;
  }
  int «yakin¦closeness» = constrain(map(c.«guc¦strength», -95, -40, 0, 20), 0, 20);
  Serial.printf("%4d dBm ", (int)c.«guc¦strength»);
  for (int i = 0; i < «yakin¦closeness»; i++) Serial.print('#');
  Serial.println();
  for (int i = 0; i < 2 + «yakin¦closeness» / 2; i++) {  // «Yaklaştıkça sıklaşır.¦Gets faster as you come closer.»
    digitalToggle(LED_BUILTIN);
    delay(500 / (2 + «yakin¦closeness» / 2));
  }
}
