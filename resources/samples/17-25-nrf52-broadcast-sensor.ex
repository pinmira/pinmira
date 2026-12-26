name: «NRF52_Yayin_Yapan_Olcer¦NRF52_Broadcast_Sensor»
title: «nRF52: Bağlantı kurmadan ölçüm yayınla (BTHome)¦nRF52: Send readings without any connection (BTHome)»
cat: families
boards: nrf52
about: «Kart ölçümü Bluetooth ilanının içine koyar: eşleşme, bağlantı ve ayar yoktur, menzildeki her alıcı duyar. Paket açık BTHome v2 biçimindedir; Home Assistant kartı kendiliğinden tanır. Radyo dakikada yalnız birkaç kez ve milisaniyelerle açılır, kalan sürede çip uyur; böyle vericiler bu yüzden düğme pille çalışabilir.¦The board puts its reading inside the Bluetooth advertisement: no pairing, no connection and no settings, and every receiver in range hears it. The packet has the open BTHome v2 format, which Home Assistant recognises by itself. The radio is on only a few times a minute and for milliseconds, and the chip sleeps for the rest; that is how such senders can run on a coin cell.»
try: «Telefonda nRF Connect ile “Kart-1” ilanını aç: 0xFCD2 verisi monitördeki baytların aynısıdır. Parmağını çipe koy ve sıcaklık baytlarının değiştiğini gör. Kendi algılayıcını olc() içine ekle.¦Open the advertisement of “Board-1” in nRF Connect on a phone: the 0xFCD2 data are the same bytes as in the monitor. Put a finger on the chip and see the temperature bytes change. Add your own sensor in measure().»
---
#include <bluefruit.h>

const uint32_t «ARALIK¦PERIOD» = 60000;  // ms
byte «paket¦packet»[] = {
  0xD2, 0xFC,        // «BTHome'un Bluetooth numarası 0xFCD2, küçük bayt önce¦Bluetooth number of BTHome, 0xFCD2, small byte first»
  0x40,              // «Sürüm 2, şifresiz¦Version 2, not encrypted»
  0x00, 0,           // «Paket sayacı: alıcı, aynı ilanı ikinci kez işlemez.¦Packet counter: a receiver does not count the same advertisement twice.»
  0x02, 0, 0,        // «Sıcaklık, 0,01 °C, işaretli 16 bit¦Temperature, 0.01 °C, signed 16 bits»
  0x0C, 0, 0,        // «Besleme, mV, 16 bit¦Supply, mV, 16 bits»
};                   // «Alanların numaraları küçükten büyüğe gitmelidir.¦The numbers of the fields must go from low to high.»

void «olc¦measure»() {
  int16_t t = lroundf(readCPUTemperature() * 100);
  analogReference(AR_INTERNAL);  // «Beslemeden bağımsız, 0-3,6 V¦Independent of the supply, 0-3.6 V»
  analogReadResolution(12);
  uint16_t mV = analogReadVDD() * 3600UL / 4096;
  «paket¦packet»[4]++;
  «paket¦packet»[6] = t;
  «paket¦packet»[7] = t >> 8;
  «paket¦packet»[9] = mV;
  «paket¦packet»[10] = mV >> 8;
}

void «yayinla¦broadcast»() {
  BLEAdvertising &«ilan¦adv» = Bluefruit.Advertising;
  «ilan¦adv».stop();
  «ilan¦adv».clearData();
  «ilan¦adv».addFlags(BLE_GAP_ADV_FLAGS_LE_ONLY_GENERAL_DISC_MODE);
  «ilan¦adv».addData(BLE_GAP_AD_TYPE_SERVICE_DATA, «paket¦packet», sizeof(«paket¦packet»));
  bool «sigdi¦fits» = «ilan¦adv».addName();  // «Bir ilana 31 bayt sığar; kısa ad seç.¦An advertisement holds 31 bytes; choose a short name.»
  «ilan¦adv».start(3);                       // «Üç saniye boyunca yinele, sonra sus.¦Repeat for three seconds, then be silent.»
  for (byte b : «paket¦packet») Serial.printf("%02X ", b);
  Serial.println(«sigdi¦fits» ? "" : "«ad sigmadi¦the name does not fit»");
}

void setup() {
  Serial.begin(115200);
  Bluefruit.begin();
  Bluefruit.autoConnLed(false);
  Bluefruit.setName("«Kart-1¦Board-1»");
  Bluefruit.Advertising.setType(BLE_GAP_ADV_TYPE_NONCONNECTABLE_NONSCANNABLE_UNDIRECTED);  // «Kimse bağlanamaz.¦Nobody can connect.»
  Bluefruit.Advertising.setIntervalMS(500, 500);
  Bluefruit.Advertising.setFastTimeout(3);  // «Kitaplığın ön değeri 30 saniyedir ve start(3) onu kısaltmaz.¦The library starts with 30 seconds, and start(3) does not shorten them.»
  Bluefruit.Advertising.restartOnDisconnect(false);
}

void loop() {
  «olc¦measure»();
  «yayinla¦broadcast»();
  delay(«ARALIK¦PERIOD»);  // «Bu sürede çip uyur; yalnız radyo ve saat onu uyandırır.¦The chip sleeps during this time; only the radio and the clock wake it.»
}
