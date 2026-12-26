name: «I2C_Karti_Oku¦I2C_Read_Board»
title: «I2C ile algılayıcı kartı oku (master)¦Read the sensor board over I2C (master)»
cat: bus
parts: «“Arduino bir I2C algılayıcısı olsun” örneği yüklü ikinci bir kart¦A second board with the example “Turn an Arduino into an I2C sensor”»
wiring: «İki kartın SDA, SCL ve GND uçları birbirine (Uno'da SDA A4, SCL A5). 3,3 V ile çalışan bir kart ancak seviye çevirici ile bağlanır¦Join SDA, SCL and GND of both boards (on an Uno SDA is A4, SCL is A5). Connect a 3.3 V board only through a level shifter»
about: «Önce kimliği sorar, sonra değeri okur ve karşı karttaki LED'i yakıp söndürür. Sayaç değişmiyorsa kart cevap veriyor ama ölçüm yapmıyordur; bu fark hata ararken çok zaman kazandırır.¦Asks for the identity first, then reads the value and switches the LED on the other board. If the counter does not change, the board answers but has stopped measuring; knowing the difference saves a lot of time when looking for a fault.»
try: «Program çalışırken SDA kablosunu çıkar ve yeniden tak: program takılmaz, hatayı yazar ve kaldığı yerden sürer.¦Pull out the SDA wire while it runs and put it back: the program does not hang, it reports the error and goes on.»
---
#include <Wire.h>

const byte «ADRES¦ADDRESS» = 0x12;
enum «Yazmac¦Register» : byte { «KIMLIK¦IDENTITY», «SAYAC¦COUNTER», «DEGER_ALT¦VALUE_LOW», «DEGER_UST¦VALUE_HIGH», «LAMBA¦LAMP» };

bool «lambaYaz¦writeLamp»(bool «acik¦on») {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write((byte)«LAMBA¦LAMP»);
  Wire.write((byte)«acik¦on»);
  return Wire.endTransmission() == 0;
}

bool «oku¦readRegisters»(byte «ilk¦first», byte *«veri¦data», int n) {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(«ilk¦first»);
  byte «hata¦error» = Wire.endTransmission();
  if («hata¦error» != 0) {
    Serial.print("«I2C hatasi¦I2C error» ");
    Serial.println(«hata¦error»);  // «2: bu adreste kimse yok, 5: hat takıldı¦2: nobody at this address, 5: the bus is stuck»
    return false;
  }
  if ((int)Wire.requestFrom((int)«ADRES¦ADDRESS», n) != n) return false;
  for (int i = 0; i < n; i++) «veri¦data»[i] = Wire.read();
  return true;
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
#ifdef ARDUINO_ARCH_AVR
  Wire.setWireTimeout(5000, true);  // «Bu satır olmazsa AVR'de takılan bir hat programı sonsuza dek bekletir.¦Without this line a stuck bus stops the program for ever on AVR boards.»
#endif
}

void loop() {
  static byte «sonSayac¦lastCounter» = 0;
  static bool «lamba¦lamp» = false;
  byte v[4];
  delay(500);
  if (!«oku¦readRegisters»(«KIMLIK¦IDENTITY», v, 4)) return;
  if (v[«KIMLIK¦IDENTITY»] != 0x5A) {
    Serial.println("«bu adreste baska bir cihaz var¦a different device has this address»");
    return;
  }
  if (v[«SAYAC¦COUNTER»] == «sonSayac¦lastCounter») {
    Serial.println("«kart cevap veriyor ama olcmuyor¦the board answers but does not measure»");
  } else {
    Serial.print("«deger¦value»: ");
    Serial.println(v[«DEGER_UST¦VALUE_HIGH»] << 8 | v[«DEGER_ALT¦VALUE_LOW»]);
  }
  «sonSayac¦lastCounter» = v[«SAYAC¦COUNTER»];
  «lamba¦lamp» = !«lamba¦lamp»;
  «lambaYaz¦writeLamp»(«lamba¦lamp»);
}
