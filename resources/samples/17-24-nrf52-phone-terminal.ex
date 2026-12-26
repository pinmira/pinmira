name: «NRF52_Telefon_Terminali¦NRF52_Phone_Terminal»
title: «nRF52: Telefondan yazışarak kartı yönet (Bluetooth LE UART)¦nRF52: Control the board by chatting from a phone (Bluetooth LE UART)»
cat: families
boards: nrf52
about: «Bluetooth LE'de hazır bir “seri port” yoktur; Nordic'in UART hizmeti bunu iki karakteristikle kurar ve telefon uygulamalarının çoğu onu tanır. nRF52'nin radyosu ve işlemcisi aynı çiptedir: telefon yokken kart yalnız kısa ilanlar yayar ve arada uyur, bu da pili korur.¦Bluetooth LE has no ready-made “serial port”; Nordic's UART service builds one from two characteristics, and most phone apps know it. The radio and the processor of the nRF52 are in one chip: with no phone around the board only sends short advertisements and sleeps in between, which spares the battery.»
try: «Telefona nRF Toolbox (UART) ya da Bluefruit Connect uygulamasını kur, “Kart” cihazına bağlan ve “yardim” yaz. Monitöre yazdıkların da telefona gider. Yakındaki herkes bağlanabilir; önemli bir şeyi bu hâliyle açma.¦Install nRF Toolbox (UART) or Bluefruit Connect on a phone, connect to “Board” and type “help”. What you type in the monitor goes to the phone as well. Anybody nearby can connect, so do not switch anything important with it as it is.»
---
#include <bluefruit.h>

BLEUart «telefon¦phone»;

void «baglandi¦onConnect»(uint16_t «hat¦handle») {
  char «ad¦name»[32] = "";
  Bluefruit.Connection(«hat¦handle»)->getPeerName(«ad¦name», sizeof(«ad¦name»));
  Serial.printf("«baglandi¦connected»: %s\n", «ad¦name»);
}

void «ayrildi¦onDisconnect»(uint16_t, uint8_t «neden¦reason») {
  Serial.printf("«ayrildi, neden¦disconnected, reason» 0x%02X\n", «neden¦reason»);
}

void «ilanEt¦advertise»() {
  Bluefruit.Advertising.addFlags(BLE_GAP_ADV_FLAGS_LE_ONLY_GENERAL_DISC_MODE);
  Bluefruit.Advertising.addService(«telefon¦phone»);
  Bluefruit.ScanResponse.addName();  // «128 bitlik numara ilanı doldurur; ad ikinci pakete kalır.¦The 128-bit number fills the advertisement, so the name goes into a second packet.»
  Bluefruit.Advertising.restartOnDisconnect(true);
  // «İlk 30 saniye sık (20 ms), sonra seyrek (1 s): çabuk bulunur, sonra pili korur.¦Often (20 ms) for 30 seconds, then rarely (1 s): found quickly, then easy on the battery.»
  Bluefruit.Advertising.setIntervalMS(20, 1000);
  Bluefruit.Advertising.setFastTimeout(30);
  Bluefruit.Advertising.start(0);  // «0: hiç durma¦0: never stop»
}

void «cevapla¦answer»(String s) {
  s.trim();
  s.toLowerCase();
  if (s == "«isik¦light»") {
    digitalToggle(LED_BUILTIN);
    «telefon¦phone».println(digitalRead(LED_BUILTIN) == LED_STATE_ON ? "«isik acik¦light on»" : "«isik kapali¦light off»");
  } else if (s == "«sicaklik¦temperature»") {
    «telefon¦phone».print(readCPUTemperature(), 1);
    «telefon¦phone».println(" C («cipin kendisi¦the chip itself»)");
  } else if (s == "«sure¦uptime»") {
    «telefon¦phone».print(millis() / 60000);
    «telefon¦phone».println(" «dakikadir calisiyor¦minutes running»");
  } else {
    «telefon¦phone».println("«komutlar: isik, sicaklik, sure¦commands: light, temperature, uptime»");
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  Bluefruit.begin();
  Bluefruit.autoConnLed(false);
  Bluefruit.setName("«Kart¦Board»");
  Bluefruit.Periph.setConnectCallback(«baglandi¦onConnect»);
  Bluefruit.Periph.setDisconnectCallback(«ayrildi¦onDisconnect»);
  «telefon¦phone».begin();
  «telefon¦phone».setTimeout(50);  // «Bazı uygulamalar satır sonu göndermez; kısa bir sessizlik de mesajı bitirir.¦Some apps send no end of line; a short silence ends the message too.»
  «ilanEt¦advertise»();
}

void loop() {
  if («telefon¦phone».available()) {
    String s = «telefon¦phone».readStringUntil('\n');
    Serial.print("< ");
    Serial.println(s);
    «cevapla¦answer»(s);
  }
  if (Serial.available()) {
    String s = Serial.readStringUntil('\n');
    if («telefon¦phone».notifyEnabled()) «telefon¦phone».println(s);
    else Serial.println("«telefon dinlemiyor¦the phone is not listening»");
  }
  delay(20);  // «delay() sırasında çip uyur, radyo kendi işine devam eder.¦During delay() the chip sleeps, while the radio goes on with its work.»
}
