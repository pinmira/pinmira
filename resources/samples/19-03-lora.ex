name: «LoRa_Uzak_Dugme¦LoRa_Remote_Button»
title: «Kilometrelerce öteye düğme: iki kart arasında LoRa¦A button kilometres away: LoRa between two boards»
cat: network
boards: avr, megaavr, renesas_uno, samd, stm32, pico, esp32
lib: LoRa
parts: «Her kart için: SX1276/SX1278 LoRa modülü (RFM95, Ra-01, Ra-02) ve anteni, düğme, LED, 220 Ω direnç¦For each board: SX1276/SX1278 LoRa module (RFM95, Ra-01, Ra-02) with its antenna, push button, LED, 220 Ω resistor»
wiring: «ÖNCE ANTENİ TAK: antensiz yayın modülü bozabilir. Modül 3,3 V'luktur: VCC → 3.3V, GND → GND, NSS → 5, RST → 4, SCK, MISO, MOSI → kartın SPI pinleri (Uno'da 13, 12, 11; Pico'da GP18, GP16, GP19; Blue Pill'de PA5, PA6, PA7). Yayında 50 mA'yı aşabilir: Uno'nun 3.3V pini yetmez, ayrı bir 3,3 V regülatör kullan. 5 V kartta NSS, RST, SCK ve MOSI, 74HC4050 ya da 74LVC245 gibi bir tampondan geçer (I2C için satılan MOSFET'li çevirici 8 MHz'e yetişmez; ders 3-5). Pin 2 → düğme → GND. Pin 15 (Uno'da A1) → 220 Ω → LED → GND. Blue Pill'de 5, 4, 2 ve 15 numaralı pinler PB4, PB5, PB7 ve PB13'tür.¦FIT THE ANTENNA FIRST: sending without one can destroy the module. The module works with 3.3 V: VCC → 3.3V, GND → GND, NSS → 5, RST → 4, SCK, MISO, MOSI → the SPI pins of the board (13, 12, 11 on an Uno; GP18, GP16, GP19 on a Pico; PA5, PA6, PA7 on a Blue Pill). It can take more than 50 mA while sending: too much for the 3.3V pin of an Uno, so use a 3.3 V regulator of its own there. On a 5 V board NSS, RST, SCK and MOSI go through a buffer such as a 74HC4050 or 74LVC245 (the MOSFET shifters sold for I2C are too slow for 8 MHz; lesson 3-5). Pin 2 → button → GND. Pin 15 (A1 on an Uno) → 220 Ω → LED → GND. On a Blue Pill the pins 5, 4, 2 and 15 are PB4, PB5, PB7 and PB13.»
about: «Düğme öbür karttaki LED'i yakar; öbür kart “aldım” demezse mesaj en çok üç kez yinelenir. LoRa yavaş ama çok duyarlıdır: modem, internet ve abonelik olmadan açık arazide kilometreler geçer. Frekans herkesindir; program her yayının süresini ölçer ve onun 99 katı kadar susar, böylece zamanın yüzde birini aşmaz.¦The button switches the LED of the other board; if that one does not answer “got it”, the message is repeated up to three times. LoRa is slow but very sensitive: it covers kilometres of open country without router, internet or subscription. The air belongs to everybody, so the program measures each transmission and stays silent 99 times as long: it never uses more than one per cent of the time.»
try: «İkinci karta BEN 2, ESI 1 yazıp yükle. Monitörde sinyal gücünü izleyerek uzaklaş: kaç duvar, kaç sokak? Sonra iki kartta da setSpreadingFactor(10) yap: menzil artar ama yayın ve arkasındaki sessizlik kat kat uzar.¦Load the second board with ME 2 and PARTNER 1. Walk away while you watch the signal strength: how many walls, how many streets? Then use setSpreadingFactor(10) on both boards: more range, but every message and the silence after it take many times longer.»
---
#include <LoRa.h>
#include <SPI.h>

const byte «BEN¦ME» = 1, «ESI¦PARTNER» = 2;  // «Öbür kartta tersi¦The other way round on the other board»
// «Modülünün yapıldığı ve ülkenin izin verdiği bant: Türkiye ve Avrupa'da 868,0 - 868,6 MHz, Amerika'da 915 MHz. 433 MHz'lik modülde (Ra-01, Ra-02) 433175000L yaz ve aşağıda setTxPower(10) yap: 433,05 - 434,79 MHz'in sınırı 10 mW'tır.¦The band your module is made for and your country allows: 868.0 - 868.6 MHz in Europe, 915 MHz in America. For a 433 MHz module (Ra-01, Ra-02) write 433175000L and use setTxPower(10) below: the limit of 433.05 - 434.79 MHz is 10 mW.»
const long «FREKANS¦FREQUENCY» = 868100000L;
const int «DUGME¦BUTTON» = 2, LED = 15;

struct «Mesaj¦Message» {
  byte «kime¦to», «kimden¦from», «sira¦number», «is¦task», «deger¦value»;
};
enum : byte { «LAMBA¦LAMP» = 1, «ALDIM¦GOT_IT» = 2 };

unsigned long «sessizlikBitis¦quietUntil» = 0;
byte «sira¦number»;  // «Yeni mesajı yinelenenden ayırır.¦Tells a new message from a repeated one.»

void «yolla¦send»(const «Mesaj¦Message» &m) {
  LoRa.beginPacket();
  LoRa.write((const uint8_t *)&m, sizeof(m));
  unsigned long «bas¦start» = millis();
  LoRa.endPacket();  // «Yayın bitene kadar bekler.¦Waits until everything is on the air.»
  unsigned long «simdi¦now» = millis();
  if ((long)(«sessizlikBitis¦quietUntil» - «simdi¦now») < 0) «sessizlikBitis¦quietUntil» = «simdi¦now»;
  «sessizlikBitis¦quietUntil» += («simdi¦now» - «bas¦start» + 1) * 99;  // «Cevaplar da bu hesaba yazılır.¦Answers count as well.»
}

bool «al¦receive»(«Mesaj¦Message» &m) {
  if (LoRa.parsePacket() != (int)sizeof(m)) return false;  // «Başkalarının paketleri de duyulur; boyu tutmayan bizim değildir.¦Packets of other people are heard, too; one of a different length is not ours.»
  LoRa.readBytes((uint8_t *)&m, sizeof(m));
  return m.«kime¦to» == «BEN¦ME» && m.«kimden¦from» == «ESI¦PARTNER»;
}

void «isle¦handle»(const «Mesaj¦Message» &m) {
  if (m.«is¦task» != «LAMBA¦LAMP») return;
  static int «sonSira¦lastNumber» = -1;
  static bool «yanik¦lit» = false;
  if (m.«sira¦number» != «sonSira¦lastNumber») {  // «Cevabımız kaybolduysa aynı mesaj yeniden gelir; lamba iki kez değişmesin.¦If our answer got lost, the same message comes again; the lamp must not change twice.»
    «sonSira¦lastNumber» = m.«sira¦number»;
    «yanik¦lit» = !«yanik¦lit»;
    digitalWrite(LED, «yanik¦lit» ? HIGH : LOW);
  }
  Serial.print("«mesaj¦message» RSSI:");
  Serial.print(LoRa.packetRssi());  // «dBm: -30 çok yakın, -120 dolayı sınır¦dBm: -30 is very close, around -120 is the limit»
  Serial.print(" SNR:");
  Serial.println(LoRa.packetSnr());
  delay(20);  // «Gönderen, yayından dinlemeye geçsin.¦Give the sender time to change from sending to listening.»
  «yolla¦send»({«ESI¦PARTNER», «BEN¦ME», m.«sira¦number», «ALDIM¦GOT_IT», «yanik¦lit»});
}

void «dinle¦listen»() {
  «Mesaj¦Message» m;
  if («al¦receive»(m)) «isle¦handle»(m);
}

bool «ilet¦deliver»() {
  «sira¦number»++;
  for (byte «deneme¦attempt» = 1; «deneme¦attempt» <= 3; «deneme¦attempt»++) {
    while ((long)(millis() - «sessizlikBitis¦quietUntil») < 0) «dinle¦listen»();  // «Yüzde bir kuralı: burada birkaç saniye sürer.¦The one per cent rule: a few seconds here.»
    delay(random(100));  // «İki kart aynı anda konuşuyorsa yeniden denerken ayrışsınlar.¦If both boards spoke at once, this pulls them apart at the next attempt.»
    «yolla¦send»({«ESI¦PARTNER», «BEN¦ME», «sira¦number», «LAMBA¦LAMP», 0});
    unsigned long «bas¦start» = millis();
    while (millis() - «bas¦start» < 1500) {
      «Mesaj¦Message» m;
      if (!«al¦receive»(m)) continue;
      if (m.«is¦task» == «ALDIM¦GOT_IT» && m.«sira¦number» == «sira¦number») {
        Serial.print("«ulasti, deneme¦delivered, attempt» ");
        Serial.println(«deneme¦attempt»);
        return true;
      }
      «isle¦handle»(m);
    }
  }
  Serial.println("«ulasmadi¦not delivered»");
  return false;
}

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED, OUTPUT);
  Serial.begin(115200);
  LoRa.setPins(5, 4, -1);  // «DIO0 gerekmez: paket geldi mi diye çip SPI'dan sorulur.¦DIO0 is not needed: the chip is asked over SPI whether a packet has come.»
  while (!LoRa.begin(«FREKANS¦FREQUENCY»)) {
    Serial.println("«LoRa modulu cevap vermiyor: kablolara ve 3.3V beslemeye bak¦no answer from the LoRa module: check the wires and the 3.3V supply»");
    delay(2000);
  }
  LoRa.setTxPower(14);           // «dBm = 25 mW: Avrupa'da 868,0 - 868,6 MHz bandının sınırı¦dBm = 25 mW: the limit of the band 868.0 - 868.6 MHz in Europe»
  LoRa.setSpreadingFactor(7);    // «7: en hızlı, 12: en uzak¦7: fastest, 12: farthest»
  LoRa.enableCrc();  // «Bozulan paket hiç gelmemiş sayılır.¦A damaged packet counts as not received.»
  LoRa.receive();  // «Rastgele sayı antendeki gürültüden gelir; çip onu yalnız dinlerken ölçer.¦The random number comes from the noise at the antenna, and the chip measures it only while it listens.»
  unsigned long «tohum¦seed» = 0;
  for (byte i = 0; i < 32; i++) {
    delay(1);
    «tohum¦seed» = «tohum¦seed» << 1 | (LoRa.random() & 1);
  }
  LoRa.idle();
  randomSeed(«tohum¦seed»);
  «sira¦number» = random(256);  // «Yeniden başlayan kart eski bir numarayı kullanmasın.¦After a restart the board must not use an old number again.»
  Serial.println("«hazir¦ready»");
}

void loop() {
  «dinle¦listen»();
  static bool «onceki¦before» = false;
  static unsigned long «an¦since» = 0;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» == «onceki¦before» || millis() - «an¦since» < 30) return;  // «Bırakırken titreyen düğme ikinci bir mesaj yollamasın.¦A button that bounces when you let go must not send a second message.»
  «onceki¦before» = «basili¦pressed»;
  «an¦since» = millis();
  if («basili¦pressed») «ilet¦deliver»();
}
