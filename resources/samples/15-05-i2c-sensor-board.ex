name: «I2C_Algilayici_Kart¦I2C_Sensor_Board»
title: «Arduino bir I2C algılayıcısı olsun (slave)¦Turn an Arduino into an I2C sensor (slave)»
cat: bus
boards: avr
parts: «İkinci bir kart, potansiyometre ya da analog algılayıcı¦A second board, a potentiometer or an analog sensor»
wiring: «İki kartın SDA, SCL ve GND uçları birbirine (Uno'da SDA A4, SCL A5). Algılayıcı → A0. 3,3 V ile çalışan bir kart ancak seviye çevirici ile bağlanır¦Join SDA, SCL and GND of both boards (on an Uno SDA is A4, SCL is A5). Sensor → A0. Connect a 3.3 V board only through a level shifter»
about: «Kart, hazır bir algılayıcı gibi numaralı yazmaçlar sunar: kimlik, ölçüm sayacı, değer ve LED. Öteki kart istediği an sorar; cevap bir kesme içinde verildiği için loop() ne yaparsa yapsın gecikmez.¦The board offers numbered registers just like a bought sensor: identity, reading counter, value and LED. The other board asks whenever it likes; the answer is given in an interrupt, so it is never late, whatever loop() is doing.»
try: «Karşı karta “I2C ile algılayıcı kartı oku” örneğini yükle. Sonra yeni bir yazmaç ekle: örneğin en büyük ölçüm.¦Upload the example “Read the sensor board over I2C” to the other board. Then add a register of your own, such as the largest reading.»
---
#include <Wire.h>

const byte «ADRES¦ADDRESS» = 0x12;
enum «Yazmac¦Register» : byte { «KIMLIK¦IDENTITY», «SAYAC¦COUNTER», «DEGER_ALT¦VALUE_LOW», «DEGER_UST¦VALUE_HIGH», «LAMBA¦LAMP», «ADET¦COUNT» };
volatile byte «yazmac¦registers»[«ADET¦COUNT»] = {0x5A};
volatile byte «sira¦index» = 0;

// «Bu iki işlev kesme içinde çalışır: kısa olmalı, Serial ve delay() kullanmamalı.¦These two functions run inside an interrupt: keep them short, no Serial and no delay().»
void «geldi¦received»(int) {
  «sira¦index» = Wire.read();  // «İlk bayt yazmaç numarasıdır, kalanlar yazılacak değerlerdir.¦The first byte is the register number, the others are values to write.»
  while (Wire.available()) {
    byte «deger¦value» = Wire.read();
    if («sira¦index» == «LAMBA¦LAMP») «yazmac¦registers»[«LAMBA¦LAMP»] = «deger¦value»;  // «Ötekiler salt okunur.¦All others are read-only.»
    «sira¦index» = «sira¦index» + 1;
  }
}

void «soruldu¦requested»() {
  byte «cevap¦answer»[«ADET¦COUNT»];
  for (byte i = 0; i < «ADET¦COUNT»; i++) {
    byte «no¦reg» = «sira¦index» + i;
    «cevap¦answer»[i] = «no¦reg» < «ADET¦COUNT» ? «yazmac¦registers»[«no¦reg»] : 0xFF;
  }
  Wire.write(«cevap¦answer», sizeof(«cevap¦answer»));  // «Soran kart istediği kadarını alır.¦The asking board takes as many as it wants.»
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  Wire.begin(«ADRES¦ADDRESS»);  // «Adres verilince kart cevap veren taraf olur.¦With an address, the board becomes the side that answers.»
  Wire.onReceive(«geldi¦received»);
  Wire.onRequest(«soruldu¦requested»);
  Serial.println("«0x12 adresinde hazir¦ready at address 0x12»");
}

void loop() {
  int «olcum¦reading» = analogRead(A0);
  noInterrupts();  // «İki baytın arasına soru girerse yarısı eski, yarısı yeni değer giderdi.¦A request between the two bytes would send half an old and half a new value.»
  «yazmac¦registers»[«DEGER_ALT¦VALUE_LOW»] = lowByte(«olcum¦reading»);
  «yazmac¦registers»[«DEGER_UST¦VALUE_HIGH»] = highByte(«olcum¦reading»);
  «yazmac¦registers»[«SAYAC¦COUNTER»] = «yazmac¦registers»[«SAYAC¦COUNTER»] + 1;
  interrupts();
  digitalWrite(LED_BUILTIN, «yazmac¦registers»[«LAMBA¦LAMP»] ? HIGH : LOW);
  delay(100);
}
