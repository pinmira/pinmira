name: «S3_Ses_Dugmesi¦S3_Volume_Knob»
title: «ESP32-S3: Bilgisayarın ses düğmesi ol (USB)¦ESP32-S3: Be the volume knob of the computer (USB)»
cat: families
boards: esp32s3
parts: «Döner enkoder modülü (KY-040)¦Rotary encoder module (KY-040)»
wiring: «CLK → pin 4, DT → pin 5, SW → pin 6, + → 3.3V, GND → GND. Kabloyu kartın “USB” yazan yuvasına tak (“UART” değil).¦CLK → pin 4, DT → pin 5, SW → pin 6, + → 3.3V, GND → GND. Plug the cable into the socket marked “USB” (not “UART”).»
about: «ESP32-S3'te gerçek bir USB birimi vardır: kart kendini klavye, fare ya da burada olduğu gibi ses düğmesi olarak tanıtabilir. Bilgisayara sürücü ya da program kurmak gerekmez, telefonda bile çalışır. ESP32'de USB hiç yoktur, ESP32-C3'ün USB'si ise yalnız seri port ve hata ayıklayıcı olur.¦The ESP32-S3 has a real USB unit: the board can present itself as a keyboard, a mouse or, as here, as a volume knob. The computer needs no driver or program, and it even works with a phone. An ESP32 has no USB at all, and the USB of an ESP32-C3 can only be a serial port and a debugger.»
try: «Araçlar menüsünde USB Mode için “USB-OTG (TinyUSB)” seç, yükle ve düğmeyi çevir. Basınca ses kapanır; yarım saniye basılı tutunca müzik durur ya da sürer.¦Choose “USB-OTG (TinyUSB)” for USB Mode in the Tools menu, upload and turn the knob. A press mutes; holding it for half a second pauses or plays the music.»
---
#include "USB.h"
#include "USBHIDConsumerControl.h"

const int CLK = 4, DT = 5, SW = 6;
USBHIDConsumerControl «kumanda¦control»;
volatile int «donus¦turn» = 0;

// «İki hattın önceki ve yeni durumu birlikte yönü verir; geçersiz geçişler (titreme) 0 sayılır.¦The old and new state of both lines together give the direction; impossible changes (bounce) count as 0.»
void ARDUINO_ISR_ATTR «dondu¦onTurn»() {
  static const int8_t «TABLO¦TABLE»[16] = {0, -1, 1, 0, 1, 0, 0, -1, -1, 0, 0, 1, 0, 1, -1, 0};
  static uint8_t «durum¦state» = 3;
  «durum¦state» = ((«durum¦state» << 2) | (digitalRead(CLK) << 1) | digitalRead(DT)) & 15;
  «donus¦turn» = «donus¦turn» + «TABLO¦TABLE»[«durum¦state»];
}

void «bas¦tap»(uint16_t «tus¦key») {
  «kumanda¦control».press(«tus¦key»);
  «kumanda¦control».release();
}

void setup() {
  Serial.begin(115200);
#if ARDUINO_USB_MODE
  Serial.println("«Araclar > USB Mode: USB-OTG (TinyUSB) sec ve yeniden yukle¦choose Tools > USB Mode: USB-OTG (TinyUSB) and upload again»");
#endif
  pinMode(CLK, INPUT_PULLUP);
  pinMode(DT, INPUT_PULLUP);
  pinMode(SW, INPUT_PULLUP);
  attachInterrupt(CLK, «dondu¦onTurn», CHANGE);
  attachInterrupt(DT, «dondu¦onTurn», CHANGE);
  «kumanda¦control».begin();
  USB.productName("«Ses Dugmesi¦Volume Knob»");
  USB.begin();
}

void loop() {
  static int «onceki¦last» = 0;
  int «simdi¦now» = «donus¦turn» / 4;  // «Bir tık dört geçiştir.¦One click is four changes.»
  while («onceki¦last» < «simdi¦now») {
    «bas¦tap»(CONSUMER_CONTROL_VOLUME_INCREMENT);
    «onceki¦last»++;
  }
  while («onceki¦last» > «simdi¦now») {
    «bas¦tap»(CONSUMER_CONTROL_VOLUME_DECREMENT);
    «onceki¦last»--;
  }

  if (digitalRead(SW) == LOW) {
    uint32_t t = millis();
    while (digitalRead(SW) == LOW) delay(5);
    t = millis() - t;
    if (t >= 500) «bas¦tap»(CONSUMER_CONTROL_PLAY_PAUSE);
    else if (t >= 20) «bas¦tap»(CONSUMER_CONTROL_MUTE);
  }
  delay(5);
}
