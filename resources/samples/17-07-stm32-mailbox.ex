name: «STM32_Posta_Kutusu¦STM32_Mailbox»
title: «STM32: Kapak açılınca uyanan posta kutusu (STOP kipi)¦STM32: Mailbox that wakes up when it is opened (STOP mode)»
cat: families
boards: stm32
lib: STM32duino Low Power, STM32duino RTC
parts: «Reed kontak (mıknatıs yaklaşınca kapanan), mıknatıs, 1 MΩ direnç¦Reed switch (closes near a magnet), magnet, 1 MΩ resistor»
wiring: «PA1 → reed kontak → GND; 1 MΩ, PA1 ile 3.3V arasında. Mıknatıs kapakta, kontak gövdede; kapak kapalıyken yan yana gelirler.¦PA1 → reed switch → GND; 1 MΩ between PA1 and 3.3V. The magnet sits on the lid and the switch on the box, side by side while the lid is closed.»
about: «STOP kipinde saatler durur ama RAM yaşar: program açılışa dönmez, uyuduğu satırdan devam eder. Çipi RTC'nin alarmı ya da pindeki bir değişim uyandırır. STM32F103 çipinin veri sayfası bu kip için yaklaşık 14 µA verir; karttaki LED ve regülatör ise çok daha fazlasını çeker.¦In STOP mode the clocks stand still but the RAM stays alive: the program does not start again, it goes on at the line where it fell asleep. An alarm of the RTC or a change on the pin wakes the chip. The data sheet of the STM32F103 gives about 14 µA for this mode; the LED and the regulator of the board draw much more.»
try: «Mıknatısı birkaç kez uzaklaştır ve sayının uykudan sonra da sürdüğünü gör. SAAT_BASI değerini 10 saniye yap. Kart uyurken yükleme başlamazsa RESET düğmesini basılı tut ve yükleme başlayınca bırak. Çipin kendi USB'si (CDC) uykuda kopar; yazıları ST-Link'in ya da bir USB-seri çeviricinin portundan oku.¦Take the magnet away a few times and see that the count survives the sleep. Set ALIVE to 10 seconds. If an upload does not start because the chip sleeps, hold RESET and let go when the upload begins. The USB of the chip itself (CDC) breaks off during sleep; read the output through the port of the ST-Link or a USB serial adapter.»
---
#include <STM32LowPower.h>

const uint32_t «SAAT_BASI¦ALIVE» = 60UL * 60 * 1000;  // «Olay olmasa da saatte bir haber ver.¦Report once an hour even if nothing happens.»
const int «KONTAK¦SWITCH» = PA1;
volatile bool «acildi¦opened» = false;

void «uyandi¦wokeUp»() {
  «acildi¦opened» = true;
}

void setup() {
  Serial.begin(115200);
  LowPower.begin();
  // «Kapak kapalıyken kontak da kapalıdır. İçteki 40 kΩ'luk direnç sürekli 80 µA çekerdi; 1 MΩ 3 µA çeker.¦While the lid is closed, so is the switch. The internal 40 kΩ would draw 80 µA all the time; 1 MΩ draws 3 µA.»
  pinMode(«KONTAK¦SWITCH», INPUT);
  LowPower.attachInterruptWakeup(«KONTAK¦SWITCH», «uyandi¦wokeUp», RISING, DEEP_SLEEP_MODE);
  Serial.println("«hazir¦ready»");
}

void loop() {
  static uint32_t «mektup¦letters» = 0, «rapor¦reports» = 0;
  Serial.flush();  // «Uyumadan önce son harf çıksın.¦Let the last letter out before sleeping.»
  if (!«acildi¦opened») LowPower.deepSleep(«SAAT_BASI¦ALIVE»);  // «Tam bu sırada açılan kapak bir saat beklemesin.¦A lid opened just now must not wait for an hour.»

  // «Uyanınca program buradan sürer; değişkenler yerindedir.¦After waking up the program goes on here, with all its variables.»
  if («acildi¦opened») {
    delay(50);  // «Kontak titremesi¦Contact bounce»
    «acildi¦opened» = false;
    if (digitalRead(«KONTAK¦SWITCH») == HIGH) Serial.printf("«kapak acildi¦lid opened», %lu\n", (unsigned long)++«mektup¦letters»);
    // «Burada radyo ya da GSM modülünle haber gönder.¦Send a message with your radio or GSM module here.»
  } else {
    Serial.printf("«yasiyorum¦alive», «rapor¦report» %lu, «mektup¦letters» %lu\n", (unsigned long)++«rapor¦reports», (unsigned long)«mektup¦letters»);
  }
}
