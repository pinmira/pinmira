name: «BLE_Lamba_Dugme¦BLE_Lamp_Button»
title: «Bluetooth ile lamba: telefondan ya da ikinci karttan¦A lamp over Bluetooth: from a phone or from a second board»
cat: network
boards: esp32
parts: «Bir ya da iki ESP32; lamba kartında LED ve 220 Ω direnç, düğme kartında düğme¦One or two ESP32 boards; an LED and 220 Ω resistor for the lamp, a push button for the button board»
wiring: «Lamba: pin 5 → 220 Ω → LED → GND. Düğme: pin 4 → düğme → GND¦Lamp: pin 5 → 220 Ω → LED → GND. Button: pin 4 → button → GND»
about: «BLE'de bir taraf değerlerini sergiler (çevre birim), öbürü onu bulup okur ve yazar (merkez). Burada lamba, yazılabilen bir değerdir: 1 yazan yakar. WiFi, modem ve parola gerekmez. Düğme kartı lambayı adıyla değil hizmet numarasıyla arar; ad herkeste aynı olabilir.¦With BLE one side puts its values on show (the peripheral) and the other finds it, reads and writes (the central). Here the lamp is a value you can write: 1 turns it on. No WiFi, router or password is needed. The button board looks for the number of the service, not for the name, because anybody may use the same name.»
try: «Önce yalnız lamba kartı: telefonda nRF Connect ile “Lamba”ya bağlan ve değere 01 yaz. Sonra ikinci karta ROL değerini DUGME yapıp yükle. Aynı anda ikisi de bağlanabiliyor mu?¦First the lamp alone: connect to “Lamp” with nRF Connect on a phone and write 01 to the value. Then load a second board with ROLE set to BUTTON. Can both be connected at the same time?»
---
#include <BLE.h>  // «ESP32 paketinin 4.0 ve sonraki sürümleriyle gelir.¦Comes with version 4.0 and later of the ESP32 package.»

enum «Rol¦Role» { «LAMBA¦LAMP», «DUGME¦BUTTON» };
const «Rol¦Role» «ROL¦ROLE» = «LAMBA¦LAMP»;

const int LED = 5, «DUGME_PINI¦BUTTON_PIN» = 4;
// «Rastgele üretilmiş iki numara. Kendi projen için yenilerini üret: çakışma olasılığı yok denecek kadar azdır.¦Two numbers made at random. Make new ones for your own project: a clash is next to impossible.»
const BLEUUID «HIZMET¦SERVICE»("6f1d5c1e-3b0a-4c57-9a64-52e8f0a7b1c0"), «DEGER¦VALUE»("6f1d5c1f-3b0a-4c57-9a64-52e8f0a7b1c0");

// --- «Lamba: değerini sergiler, yazılmasını bekler.¦The lamp: shows its value and waits for somebody to write it.»
bool «lambaBaslat¦startLamp»() {
  if (!BLE.begin("«Lamba¦Lamp»")) return false;
  BLEServer «sunucu¦server» = BLE.createServer();
  «sunucu¦server».advertiseOnDisconnect(true);  // «Bağlanan ayrılınca yeniden görünür ol.¦Become visible again when the other side leaves.»
  BLEService «hizmet¦service» = «sunucu¦server».createService(«HIZMET¦SERVICE»);
  BLECharacteristic «deger¦value» = «hizmet¦service».createCharacteristic(«DEGER¦VALUE», BLEProperty::Read | BLEProperty::Write, BLEPermission::ReadWriteOpen);
  «deger¦value».setValue(uint8_t(0));
  «deger¦value».onWrite([](BLECharacteristic &c, const BLEConnInfo &) {
    size_t n = 0;
    const uint8_t *p = c.getValue(&n);
    if (n != 1 || p[0] > 1) return;  // «Herkes her şeyi yazabilir; yalnız 0 ve 1 kabul edilir.¦Anybody can write anything; accept only 0 and 1.»
    digitalWrite(LED, p[0]);
    Serial.println(p[0] ? "«yandi¦on»" : "«sondu¦off»");
  });
  if (!«sunucu¦server».start()) return false;
  BLEAdvertising «ilan¦advertising» = BLE.getAdvertising();
  «ilan¦advertising».addServiceUUID(«HIZMET¦SERVICE»);
  return (bool)«ilan¦advertising».start();
}

// --- «Düğme: lambayı arar, bağlanır, değerini değiştirir.¦The button: looks for the lamp, connects and changes its value.»
BLEClient «baglanti¦connection»;
BLERemoteCharacteristic «uzak¦remote»;
BTAddress «adres¦address»;
volatile bool «bulundu¦found» = false;

void «ara¦search»() {
  «bulundu¦found» = false;
  BLE.getScan().start(0);  // «0: bulunana kadar¦0: until it is found»
  Serial.println("«lamba araniyor¦looking for the lamp»");
}

bool «dugmeBaslat¦startButton»() {
  if (!BLE.begin("«Dugme¦Button»")) return false;
  BLE.getScan().onResult([](const BLEAdvertisedDevice &d) {
    if («bulundu¦found» || !d.isAdvertisingService(«HIZMET¦SERVICE»)) return;
    «adres¦address» = d.getAddress();
    «bulundu¦found» = true;  // «Burada bağlanma: bu işlev çabuk bitmeli.¦Do not connect here: this function must end quickly.»
    BLE.getScan().stop();
  });
  «ara¦search»();
  return true;
}

bool «baglan¦connect»() {
  «baglanti¦connection» = BLE.createClient();
  if (!«baglanti¦connection».connect(«adres¦address») || !«baglanti¦connection».discoverServices()) return false;
  BLERemoteService «hizmet¦service» = «baglanti¦connection».getService(«HIZMET¦SERVICE»);
  if (!«hizmet¦service») return false;
  «uzak¦remote» = «hizmet¦service».getCharacteristic(«DEGER¦VALUE»);
  return (bool)«uzak¦remote»;
}

void «dugmeDon¦buttonLoop»() {
  static bool «onceki¦before» = false;
  if (!«baglanti¦connection» || !«baglanti¦connection».isConnected()) {
    if (!«bulundu¦found») return;
    if («baglan¦connect»()) {
      Serial.println("«baglandi¦connected»");
    } else {
      «baglanti¦connection».disconnect();  // «Yarım kalan bir bağlantı lambayı başkalarına kapatır.¦A connection left half open would keep the lamp busy for everybody else.»
      «ara¦search»();
    }
    return;
  }
  bool «basili¦pressed» = digitalRead(«DUGME_PINI¦BUTTON_PIN») == LOW;
  if («basili¦pressed» && !«onceki¦before») {
    uint8_t «yeni¦wanted» = «uzak¦remote».readUInt8() == 1 ? 0 : 1;  // «Önce lambaya sor: bir telefon onu bu arada değiştirmiş olabilir.¦Ask the lamp first: a phone may have changed it in the meantime.»
    if (!«uzak¦remote».writeValue(«yeni¦wanted»)) {  // «Yazma, lamba “aldım” derse başarılıdır.¦A write only succeeds when the lamp confirms it.»
      Serial.println("«yazilamadi¦could not write»");
      «baglanti¦connection».disconnect();
      «ara¦search»();
    }
  }
  «onceki¦before» = «basili¦pressed»;
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
  pinMode(«DUGME_PINI¦BUTTON_PIN», INPUT_PULLUP);
  bool «oldu¦ok» = «ROL¦ROLE» == «LAMBA¦LAMP» ? «lambaBaslat¦startLamp»() : «dugmeBaslat¦startButton»();
  Serial.println(«oldu¦ok» ? "«hazir¦ready»" : "«BLE baslamadi¦BLE did not start»");
}

void loop() {
  if («ROL¦ROLE» == «DUGME¦BUTTON») «dugmeDon¦buttonLoop»();
  delay(20);
}
