name: «Kizilotesi_Gonder¦Send_Infrared»
title: «Kendi kumandan: öğren ve gönder (kızılötesi)¦Your own remote: learn a key and send it (infrared)»
cat: sensors
boards: avr, megaavr, esp8266, pico, samd
lib: IRremote
parts: «38 kHz kızılötesi alıcı (VS1838B ya da TSOP38238), 940 nm kızılötesi LED, BC547 transistör, 100 Ω ve 1 kΩ direnç, düğme, bir kumanda¦38 kHz infrared receiver (VS1838B or TSOP38238), 940 nm infrared LED, BC547 transistor, 100 Ω and 1 kΩ resistor, push button, a remote control»
wiring: «Alıcının kubbesi sana bakarken: sol (OUT) → pin 5, orta → GND, sağ (VCC) → 5V. 5V → 100 Ω → LED'in uzun bacağı, kısa bacağı → BC547 C; E → GND; pin 4 → 1 kΩ → B. Pin 2 → düğme → GND¦With the dome of the receiver towards you: left (OUT) → pin 5, middle → GND, right (VCC) → 5V. 5V → 100 Ω → long leg of the LED, short leg → BC547 C; E → GND; pin 4 → 1 kΩ → B. Pin 2 → button → GND»
about: «Kumanda ışığını saniyede 38.000 kez kırpar; alıcı güneşi ve lambayı değil, yalnız bu titreşimi duyar. Program bastığın son tuşu öğrenir, düğmeye basınca aynı mesajı kendisi yollar. LED'i transistör sürer: ışık yalnız kısa darbelerle yandığı için pinin veremeyeceği akım kullanılabilir ve menzil birkaç metreye çıkar.¦A remote blinks its light 38,000 times a second; the receiver hears only this flicker, not the sun or a lamp. The program learns the last key you pressed and sends the same message when you press the button. A transistor drives the LED: the light comes in short bursts, so it can take more current than a pin can give, and the range grows to a few metres.»
try: «Kumandanın “sessiz” tuşunu öğret ve televizyona nişan al. LED'in yandığını gözün göremez ama telefonunun ön kamerası çoğu zaman gösterir.¦Teach it the mute key and aim at the television. Your eye cannot see the LED, but the front camera of a phone often can.»
---
#include <IRremote.hpp>

const int «ALICI¦RECEIVER» = 5, «GONDERICI¦SENDER» = 4, «DUGME¦BUTTON» = 2;
IRData «tus¦key»;  // «Öğrenilen tuş: yöntem, adres, komut¦The learned key: protocol, address, command»
bool «ogrendi¦learned» = false;

void «yaz¦print»(const char *s) {
  Serial.print(s);
  Serial.print(getProtocolString(«tus¦key».protocol));
  Serial.print(" 0x");
  Serial.print(«tus¦key».address, HEX);
  Serial.print(" 0x");
  Serial.println(«tus¦key».command, HEX);
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  IrReceiver.begin(«ALICI¦RECEIVER»);
  IrSender.begin(«GONDERICI¦SENDER»);
  Serial.println("«Kumandayi aliciya tut ve bir tusa bas¦Point the remote at the receiver and press a key»");
}

void loop() {
  if (IrReceiver.decode()) {
    IRData d = IrReceiver.decodedIRData;
    IrReceiver.resume();
    if (d.protocol == UNKNOWN) {
      Serial.println("«taninmayan sinyal: daha yakindan dene¦unknown signal: try from closer»");
    } else if (!(d.flags & IRDATA_FLAGS_IS_REPEAT)) {
      «tus¦key» = d;
      «tus¦key».flags = 0;  // «Yön ve tekrar bilgisi alınan sinyale aitti, gönderilene değil.¦These notes belonged to the signal that came in, not to the one that goes out.»
      «ogrendi¦learned» = true;
      «yaz¦print»("«ogrendim¦learned»: ");
    }
  }

  static bool «onceki¦before» = false;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«onceki¦before») {
    if (!«ogrendi¦learned») {
      Serial.println("«once bir tus ogret¦teach me a key first»");
    } else {
      IrReceiver.stop();  // «Kart kendi ışığını duyup yeni bir tuş sanmasın.¦Or the board would hear its own light and take it for a new key.»
      bool «gitti¦sent» = IrSender.write(&«tus¦key», 1);  // «1: bir de tekrar; uzun yolda ilk mesaj kaçabilir.¦1: one repetition as well, since the first message may be missed from afar.»
      IrReceiver.start();
      «yaz¦print»(«gitti¦sent» ? "«gonderdim¦sent»: " : "«kutuphane bu yontemi gonderemiyor¦the library cannot send this protocol»: ");
    }
  }
  «onceki¦before» = «basili¦pressed»;
  delay(20);
}
