name: «LoRaWAN_Istasyonu¦LoRaWAN_Station»
title: «Ölçümü ağa bırak ve uyu (LoRaWAN, The Things Network)¦Hand a reading to the network and sleep (LoRaWAN, The Things Network)»
cat: network
boards: esp32
lib: RadioLib
parts: «SX1276 LoRa modülü (RFM95, 868 MHz) ve anteni, A0'a bir algılayıcı, LED, 220 Ω direnç; yakında bir The Things Network ağ geçidi¦SX1276 LoRa module (RFM95, 868 MHz) with its antenna, a sensor on A0, LED, 220 Ω resistor; a The Things Network gateway within reach»
wiring: «ÖNCE ANTENİ TAK. VCC → 3.3V, GND → GND, NSS → 5, SCK → 18, MISO → 19, MOSI → 23, RST → 14, DIO0 → 26, DIO1 → 33. Algılayıcı → pin 36 (A0, kartta VP de yazabilir, en çok 3,3 V). Pin 4 → 220 Ω → LED → GND¦FIT THE ANTENNA FIRST. VCC → 3.3V, GND → GND, NSS → 5, SCK → 18, MISO → 19, MOSI → 23, RST → 14, DIO0 → 26, DIO1 → 33. Sensor → pin 36 (A0, may be marked VP, 3.3 V at most). Pin 4 → 220 Ω → LED → GND»
about: «Kendi modemini kurmazsın: mesajı menzildeki herhangi bir ağ geçidi alır ve internete taşır. Kart 15 dakikada bir uyanır, 2 bayt yollar, kısa süre cevap dinler ve derin uykuya döner. İki şey uykuda saklanmalıdır: oturum (RTC belleğinde) ve katılma sayacı (Flash'ta). Sayaç sıfırlanırsa ağ kartı bir daha içeri almaz; pil değişince kaybolan cihazların sık nedeni budur.¦You do not set up a router of your own: any gateway within reach takes the message and carries it to the internet. The board wakes every 15 minutes, sends 2 bytes, listens briefly for an answer and goes back to deep sleep. Two things must survive: the session (in RTC memory) and the join counter (in Flash). If the counter starts again from zero, the network no longer lets the board in; that is a common reason why devices vanish after a change of battery.»
try: «The Things Network konsolunda uygulama aç, cihazı elle ekle: EU868, LoRaWAN 1.0.4, JoinEUI sıfırlar; DevEUI ve AppKey'i ona ürettir ve aşağıya yaz. Cihazın “Live data” sayfasında baytları gör. Sonra oradan 1 numaralı kapıya 01 yolla: LED bir sonraki uyanışta yanar.¦Open an application in the console of The Things Network and add the device by hand: EU868, LoRaWAN 1.0.4, JoinEUI all zeros; let it generate DevEUI and AppKey and write them below. Watch the bytes on the “Live data” page of the device. Then send 01 to port 1 from there: the LED turns on at the next waking.»
---
#include <Preferences.h>
#include <RadioLib.h>

// «Konsoldaki değerler. AppKey gizlidir: dosyayı paylaşmadan önce sil. Her cihazın kendi anahtarı olur.¦The values from the console. The AppKey is secret: remove it before you share the file. Every device has a key of its own.»
const uint64_t JOIN_EUI = 0x0000000000000000, DEV_EUI = 0x0000000000000000;
const uint8_t APP_KEY[16] = {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00};

const uint64_t «UYKU_DK¦SLEEP_MIN» = 15;  // «Ücretsiz ağda günde en çok 30 saniye yayın yapılabilir. Yakında bir mesaj 0,05 saniye sürer, en uzak ayarda (SF12) 1,2 saniye: ağ geçidi uzaksa 60 yap.¦The free network allows 30 seconds on the air per day. A message takes 0.05 seconds when you are close and 1.2 seconds with the farthest setting (SF12): use 60 if the gateway is far away.»
const int LED = 4;

SX1276 «telsiz¦radio» = new Module(5, 26, 14, 33);  // NSS, DIO0, RST, DIO1
LoRaWANNode «dugum¦node»(&«telsiz¦radio», &EU868);
Preferences «kalici¦flash»;

RTC_DATA_ATTR uint8_t «oturum¦session»[RADIOLIB_LORAWAN_SESSION_BUF_SIZE];  // «Derin uykuda silinmez, elektrik gidince silinir.¦Survives deep sleep but not a power cut.»
RTC_DATA_ATTR bool «ledAcik¦ledOn» = false;

// «Kütüphane sayaç ya da oturum değişince bu dört işlevi kendisi çağırır.¦The library calls these four functions by itself whenever the counter or the session changes.»
void «sayacYaz¦storeCounter»(uint8_t *p, size_t n) { «kalici¦flash».putBytes("sayac", p, n); }
void «sayacOku¦loadCounter»(uint8_t *p, size_t n) {
  memset(p, 0, n);
  «kalici¦flash».getBytes("sayac", p, n);
}
void «oturumYaz¦storeSession»(uint8_t *p, size_t n) { memcpy(«oturum¦session», p, n); }
void «oturumOku¦loadSession»(uint8_t *p, size_t n) { memcpy(p, «oturum¦session», n); }

void «uyu¦sleepNow»(uint64_t «dakika¦minutes») {
  Serial.printf("«uyku¦sleep» %llu min\n", «dakika¦minutes»);
  Serial.flush();
  «telsiz¦radio».sleep();
  gpio_hold_en((gpio_num_t)LED);  // «LED uykuda da olduğu gibi kalsın.¦Keep the LED as it is during the sleep.»
  esp_deep_sleep(«dakika¦minutes» * 60 * 1000000ULL);  // «Uyanınca program setup() ile baştan başlar.¦After waking, the program starts again at setup().»
}

bool «katil¦join»() {
  «dugum¦node».setCallbackStorePersistence(«sayacYaz¦storeCounter»);
  «dugum¦node».setCallbackRestorePersistence(«sayacOku¦loadCounter»);
  «dugum¦node».setCallbackStoreSession(«oturumYaz¦storeSession»);
  «dugum¦node».setCallbackRestoreSession(«oturumOku¦loadSession»);
  «dugum¦node».beginOTAA(JOIN_EUI, DEV_EUI, nullptr, APP_KEY);  // «nullptr: LoRaWAN 1.0'da ikinci anahtar yoktur.¦nullptr: LoRaWAN 1.0 has no second key.»
  «dugum¦node».loadBuffers();                                    // «İlk açılışta boştur; bu bir hata değildir.¦Empty at the very first start, which is not an error.»
  int16_t «sonuc¦result» = «dugum¦node».activateOTAA();
  if («sonuc¦result» == RADIOLIB_LORAWAN_NEW_SESSION) Serial.println("«aga katildi¦joined the network»");
  else if («sonuc¦result» != RADIOLIB_LORAWAN_SESSION_RESTORED) Serial.printf("«katilamadi, kod¦could not join, code» %d\n", «sonuc¦result»);
  return «dugum¦node».isActivated();
}

void setup() {
  Serial.begin(115200);
  pinMode(LED, OUTPUT);
  digitalWrite(LED, «ledAcik¦ledOn»);
  gpio_hold_dis((gpio_num_t)LED);
  «kalici¦flash».begin("lorawan");
  ConfigLoRa_t «ayar¦config»;
  «ayar¦config».frequency = RADIOLIB_UNIT_MEGA(868);
  int16_t «sonuc¦result» = «telsiz¦radio».begin(«ayar¦config»);
  if («sonuc¦result» != RADIOLIB_ERR_NONE) {
    Serial.printf("«telsiz yok: kablolara bak, kod¦no radio: check the wires, code» %d\n", «sonuc¦result»);
    «uyu¦sleepNow»(1);
  }
  if (!«katil¦join»()) «uyu¦sleepNow»(5);  // «Ağ geçidi yoksa durmadan denemek pili bitirir.¦Without a gateway, trying again and again would empty the battery.»

  uint16_t «deger¦value» = analogReadMilliVolts(36);
  const uint8_t «giden¦uplink»[] = {highByte(«deger¦value»), lowByte(«deger¦value»)};
  uint8_t «gelen¦downlink»[64];
  size_t n = 0;
  «sonuc¦result» = «dugum¦node».sendReceive(«giden¦uplink», sizeof(«giden¦uplink»), 1, «gelen¦downlink», &n);
  Serial.printf("%u mV, «sonuc¦result» %d\n", «deger¦value», «sonuc¦result»);  // «0: gitti, 1 ya da 2: gitti ve cevap geldi, eksi: hata¦0: sent, 1 or 2: sent and answered, negative: error»
  if («sonuc¦result» > 0 && n == 1 && «gelen¦downlink»[0] <= 1) {
    «ledAcik¦ledOn» = «gelen¦downlink»[0];
    digitalWrite(LED, «ledAcik¦ledOn»);
  }
  «uyu¦sleepNow»(«UYKU_DK¦SLEEP_MIN»);
}

void loop() {}
