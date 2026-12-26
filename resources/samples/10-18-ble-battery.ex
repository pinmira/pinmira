name: «BLE_Pil_Gostergesi¦BLE_Battery»
title: «Bluetooth LE ile değer yayınla¦Publish a value over Bluetooth LE»
cat: network
boards: esp32
about: «Kart, telefonların tanıdığı standart “pil düzeyi” hizmetini sunar; bu yüzden telefonda özel bir uygulama gerekmez. Telefon değeri okuyabilir ya da abone olur ve her değişiklikte kendiliğinden haber alır.¦The board offers the standard “battery level” service that phones already know, so no special app is needed. A phone can read the value, or subscribe and be told about every change.»
try: «Telefonda nRF Connect gibi bir BLE tarama uygulamasıyla “Kart” cihazına bağlan ve pil düzeyine abone ol. Program değeri kendisi azaltır; yerine ölçtüğün pil yüzdesini koy.¦Connect to the device “Board” with a BLE scanner app such as nRF Connect and subscribe to the battery level. The program lowers the value by itself; put your own measured percentage there.»
---
#include <BLE.h>  // «ESP32 paketinin 4.0 ve sonraki sürümleriyle gelir.¦Comes with version 4.0 and later of the ESP32 package.»

// «Bluetooth'un herkes için ayırdığı numaralar¦Numbers that Bluetooth has set aside for everybody»
const BLEUUID «PIL_HIZMETI¦BATTERY_SERVICE»((uint16_t)0x180F), «PIL_DUZEYI¦BATTERY_LEVEL»((uint16_t)0x2A19);
BLECharacteristic «pil¦battery»;
uint8_t «yuzde¦percent» = 100;

bool «baslat¦startBle»() {
  if (!BLE.begin("«Kart¦Board»")) return false;
  BLEServer «sunucu¦server» = BLE.createServer();
  «sunucu¦server».advertiseOnDisconnect(true);  // «Telefon ayrılınca yeniden görünür ol.¦Become visible again when the phone leaves.»
  «sunucu¦server».onConnect([](BLEServer &, const BLEConnInfo &) { Serial.println("«telefon baglandi¦phone connected»"); });
  «sunucu¦server».onDisconnect([](BLEServer &, const BLEConnInfo &, uint8_t) { Serial.println("«telefon ayrildi¦phone left»"); });

  BLEService «hizmet¦service» = «sunucu¦server».createService(«PIL_HIZMETI¦BATTERY_SERVICE»);
  // «Herkes okuyabilir, kimse yazamaz. Gizli bir değer için ReadEncrypted kullan.¦Anybody may read it, nobody may write. For private values use ReadEncrypted.»
  «pil¦battery» = «hizmet¦service».createCharacteristic(«PIL_DUZEYI¦BATTERY_LEVEL», BLEProperty::Read | BLEProperty::Notify, BLEPermission::ReadOpen);
  «pil¦battery».setValue(&«yuzde¦percent», 1);
  if (!«sunucu¦server».start()) return false;

  BLEAdvertising «ilan¦advertising» = BLE.getAdvertising();
  «ilan¦advertising».addServiceUUID(«PIL_HIZMETI¦BATTERY_SERVICE»);  // «Telefon, bağlanmadan da ne sunduğunu görür.¦Lets the phone see what is on offer before it connects.»
  return (bool)«ilan¦advertising».start();
}

void setup() {
  Serial.begin(115200);
  Serial.println(«baslat¦startBle»() ? "«yayinda¦on the air»" : "«BLE baslamadi¦BLE did not start»");
}

void loop() {
  delay(5000);
  «yuzde¦percent» = «yuzde¦percent» > 0 ? «yuzde¦percent» - 1 : 100;  // «Boşalan bir pil taklidi¦Pretends to be a battery running down»
  «pil¦battery».setValue(&«yuzde¦percent», 1);
  if («pil¦battery».getSubscribedCount() > 0) «pil¦battery».notify();
  Serial.printf("%u%%\n", «yuzde¦percent»);
}
