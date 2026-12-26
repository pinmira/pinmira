name: «SAMD_Hat_Dinleyici¦SAMD_Line_Listener»
title: «SAMD21: İki cihazın konuşmasını dinle (SERCOM ile yeni seri port)¦SAMD21: Listen to two devices talking (a new serial port from a SERCOM)»
cat: families
boards: samd21
wiring: «1. cihazın TX hattı → RX (Serial1), 2. cihazın TX hattı → yeni RX (Zero: pin 10, Nano 33 IoT: pin 5, MKR: pin 1). Üç GND birleşik. Hat 5 V ise her birine 10 kΩ + 20 kΩ gerilim bölücü.¦TX line of device 1 → RX (Serial1), TX line of device 2 → new RX (Zero: pin 10, Nano 33 IoT: pin 5, MKR: pin 1). All three GND connected. For a 5 V line, a 10 kΩ + 20 kΩ voltage divider on each.»
about: «SAMD21'de altı tane SERCOM birimi vardır; her biri istediğin gibi seri port, I2C ya da SPI olur. Kart biriyle Serial1'i, buradaki program boştaki biriyle ikinci bir seri port kurar. Bilgisayarla konuşma ise USB'den gider, port harcamaz. Böylece bir GPS ile kartının ya da iki kartın ne söylediğini aynı anda görürsün.¦The SAMD21 has six SERCOM units, and each can become a serial port, I2C or SPI as you like. The board uses one for Serial1; this program turns a free one into a second serial port. Talking to the computer goes over USB and takes none. So you can watch what a GPS and its board, or two boards, say to each other at the same time.»
try: «Monitörde seçtiğin hız dinlenen hatların hızı da olur: yazılar bozuksa başka bir hız seç. 1200'ü seçme: monitör bu hızda kapanınca kart yükleme kipine geçer. h göndererek harf ve onaltılık gösterim arasında geç.¦The speed you choose in the monitor is also used for the lines: if the text is garbled, choose another one. Do not choose 1200: when the monitor closes at that speed, the board goes into upload mode. Send h to switch between letters and hex.»
---
#include "wiring_private.h"  // pinPeripheral()

// «RX pini, onun SERCOM içindeki ucu (PAD) ve pin çoğullayıcı seçimi variant.cpp dosyasındaki tablodan gelir.¦The RX pin, its place in the SERCOM (PAD) and the multiplexer choice come from the table in variant.cpp.»
#if defined(ARDUINO_SAMD_ZERO)
const int RX2 = 10, TX2 = 11;
Uart «ikinci¦second»(&sercom1, RX2, TX2, SERCOM_RX_PAD_2, UART_TX_PAD_0);
const EPioType «SECIM¦MUX» = PIO_SERCOM;
void SERCOM1_Handler() { «ikinci¦second».IrqHandler(); }
#elif defined(ARDUINO_SAMD_NANO_33_IOT)
const int RX2 = 5, TX2 = 6;
Uart «ikinci¦second»(&sercom0, RX2, TX2, SERCOM_RX_PAD_1, UART_TX_PAD_0);
const EPioType «SECIM¦MUX» = PIO_SERCOM_ALT;
void SERCOM0_Handler() { «ikinci¦second».IrqHandler(); }
#elif defined(USE_ARDUINO_MKR_PIN_LAYOUT) || defined(ARDUINO_SAMD_MKRVIDOR4000)  // «MKR ailesi¦MKR family»
const int RX2 = 1, TX2 = 0;
Uart «ikinci¦second»(&sercom3, RX2, TX2, SERCOM_RX_PAD_1, UART_TX_PAD_0);
const EPioType «SECIM¦MUX» = PIO_SERCOM;
void SERCOM3_Handler() { «ikinci¦second».IrqHandler(); }
#else
#error «Bu kart icin bos bir SERCOM ve pinlerini variant.cpp dosyasindan sec.¦Choose a free SERCOM and its pins for this board from variant.cpp.»
#endif

bool «onaltilik¦hex» = false;

void «hatlariAc¦openLines»(uint32_t «hiz¦speed») {
  Serial1.begin(«hiz¦speed»);
  «ikinci¦second».begin(«hiz¦speed»);
  pinPeripheral(RX2, «SECIM¦MUX»);  // «Yalnız dinliyoruz; TX2 pini bağlanmaz.¦We only listen; pin TX2 is not connected.»
  SerialUSB.print("\n--- ");
  SerialUSB.print(«hiz¦speed»);
  SerialUSB.println(" bit/s ---");
}

void «goster¦show»(int «kim¦who», byte b) {
  static int «onceki¦last» = 0;
  static uint32_t «an¦since» = 0;
  // «Konuşan değişince ya da 20 ms susulunca yeni satır¦A new line when the speaker changes or after 20 ms of silence»
  if («kim¦who» != «onceki¦last» || millis() - «an¦since» > 20) {
    SerialUSB.print("\n");
    SerialUSB.print(millis());
    SerialUSB.print(«kim¦who» == 1 ? " [1] " : "        [2] ");
  }
  «onceki¦last» = «kim¦who»;
  «an¦since» = millis();
  if (!«onaltilik¦hex» && b >= 32 && b < 127) {
    SerialUSB.write(b);
  } else {
    SerialUSB.print(b < 16 ? "<0" : "<");
    SerialUSB.print(b, HEX);
    SerialUSB.print(">");
  }
}

void setup() {
  SerialUSB.begin(9600);
}

void loop() {
  static uint32_t «hiz¦speed» = 0;
  if (SerialUSB.baud() != «hiz¦speed») {  // «Bilgisayardaki programın seçtiği hız¦The speed chosen by the program on the computer»
    «hiz¦speed» = SerialUSB.baud();
    if («hiz¦speed» >= 300) «hatlariAc¦openLines»(«hiz¦speed»);
  }
  if (SerialUSB.read() == 'h') «onaltilik¦hex» = !«onaltilik¦hex»;
  while (Serial1.available()) «goster¦show»(1, Serial1.read());
  while («ikinci¦second».available()) «goster¦show»(2, «ikinci¦second».read());
}
