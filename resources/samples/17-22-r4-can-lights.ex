name: «R4_CAN_Lambalar¦R4_CAN_Lights»
title: «UNO R4: Her düğme bütün lambaları açar (CAN veri yolu)¦UNO R4: Any button switches all lights (CAN bus)»
cat: families
boards: renesas_uno
parts: «Her kart için: 5 V'luk CAN alıcı-verici modülü (örneğin TJA1050), düğme, LED, 220 Ω direnç; hattın iki ucuna 120 Ω¦For each board: 5 V CAN transceiver module (TJA1050 for example), push button, LED, 220 Ω resistor; 120 Ω at both ends of the line»
wiring: «R4 WiFi: pin 10 → TX, pin 13 → RX; Minima ve Nano R4: pin 4 → TX, pin 5 → RX. Modül 5V ve GND'ye. CANH'ler birbirine, CANL'ler birbirine, kartların GND'leri de birbirine. Pin 2 → düğme → GND, pin 7 → 220 Ω → LED → GND¦R4 WiFi: pin 10 → TX, pin 13 → RX; Minima and Nano R4: pin 4 → TX, pin 5 → RX. Module to 5V and GND. Join all CANH, all CANL and the GND of all boards. Pin 2 → button → GND, pin 7 → 220 Ω → LED → GND»
about: «Arabalardaki ağ budur: iki tel, onlarca cihaz, patron yok. Mesajda alıcı adresi değil konu numarası vardır ve herkes ilgilendiğini alır. İki kart aynı anda konuşursa numarası küçük olan kazanır, öteki kendiliğinden yeniden dener. UNO R4'te CAN denetleyicisi çipin içindedir; yalnız hat sürücüsü gerekir.¦This is the network in cars: two wires, dozens of devices and no master. A message carries the number of a topic instead of an address, and everybody takes what is of interest. If two boards talk at once, the lower number wins and the other tries again by itself. The UNO R4 has the CAN controller in the chip and only needs a line driver.»
try: «Her karta ayrı bir NO ver. Tek kartla denemek için modülün yerine TX ile RX pinini kabloyla birleştir ve monitörden d gönder: kart kendi mesajlarını duyar.¦Give each board its own NUMBER. To try it with a single board, join the TX and RX pins with a wire in place of the module and send l from the monitor: the board then hears its own messages.»
---
#include <Arduino_CAN.h>

const byte «NO¦NUMBER» = 1;                                  // «Her kartta farklı, 1-9¦Different on each board, 1-9»
const uint32_t «LAMBA¦LIGHT» = 0x120, «YASIYOR¦ALIVE» = 0x200;  // «Konu numaraları; küçük olan önceliklidir. Üstüne NO eklenir, çünkü iki kart aynı numarayla konuşmamalıdır.¦Topic numbers; the smaller one goes first. NUMBER is added, since two boards must not use the same one.»
const int «DUGME¦BUTTON» = 2, LED = 7;
bool «acik¦on» = false;
uint32_t «sonDuyulan¦lastHeard»[10] = {};

void «gonder¦send»(uint32_t «konu¦topic», byte «deger¦value») {
  byte «veri¦data»[] = {«NO¦NUMBER», «deger¦value»};
  int «sonuc¦result» = CAN.write(CanMsg(CanStandardId(«konu¦topic»), sizeof(«veri¦data»), «veri¦data»));
  // «Hatta onaylayan bir kart yoksa denetleyici durmadan yeniden gönderir ve kutusu dolar.¦If no other board acknowledges, the controller keeps repeating and its box fills up.»
  if («sonuc¦result» < 0) Serial.println("«gonderilemedi: hatta baska kart var mi?¦not sent: is there another board on the line?»");
}

void «al¦receive»() {
  while (CAN.available()) {
    CanMsg m = CAN.read();
    if (m.data_length < 2) continue;
    byte «kim¦who» = m.data[0];
    if (m.getStandardId() == «LAMBA¦LIGHT» + «kim¦who») {
      «acik¦on» = m.data[1];
      digitalWrite(LED, «acik¦on»);
      Serial.print("«lamba¦light» ");
      Serial.print(«acik¦on» ? "«acik¦on»" : "«kapali¦off»");
      Serial.print(", «kart¦board» ");
      Serial.println(«kim¦who»);
    } else if (m.getStandardId() == «YASIYOR¦ALIVE» + «kim¦who» && «kim¦who» < 10) {
      if («sonDuyulan¦lastHeard»[«kim¦who»] == 0) {
        Serial.print("«katildi: kart¦joined: board» ");
        Serial.println(«kim¦who»);
      }
      «sonDuyulan¦lastHeard»[«kim¦who»] = max(millis(), 1UL);
    }
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED, OUTPUT);
  if (!CAN.begin(CanBitRate::BR_250k)) Serial.println("«CAN baslamadi¦CAN did not start»");  // «Hız herkeste aynı olmalı.¦All boards need the same speed.»
}

void loop() {
  static bool «onceki¦last» = false;
  static uint32_t «an¦since» = 0;
  «al¦receive»();

  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» && !«onceki¦last») {
    «acik¦on» = !«acik¦on»;
    digitalWrite(LED, «acik¦on»);
    «gonder¦send»(«LAMBA¦LIGHT» + «NO¦NUMBER», «acik¦on»);
  }
  «onceki¦last» = «basili¦pressed»;

  if (millis() - «an¦since» >= 1000) {
    «an¦since» = millis();
    «gonder¦send»(«YASIYOR¦ALIVE» + «NO¦NUMBER», 0);
    for (int i = 0; i < 10; i++) {
      if («sonDuyulan¦lastHeard»[i] == 0 || millis() - «sonDuyulan¦lastHeard»[i] < 3500) continue;
      «sonDuyulan¦lastHeard»[i] = 0;
      Serial.print("«sustu: kart¦gone: board» ");
      Serial.println(i);
    }
  }
  if (Serial.read() == '«d¦l»') Serial.println(CAN.enableInternalLoopback() > 0 ? "«kendimi dinliyorum¦listening to myself»" : "«olmadi¦that failed»");
  delay(20);  // «Düğme titremesi de böyle geçer.¦This also covers button bounce.»
}
