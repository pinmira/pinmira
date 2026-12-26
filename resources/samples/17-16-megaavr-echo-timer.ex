name: «Every_Beklemeden_Uzaklik¦Every_Distance_No_Waiting»
title: «Nano Every: Beklemeden uzaklık ölç (olay sistemi ve TCB)¦Nano Every: Measure distance without waiting (event system and TCB)»
cat: families
boards: megaavr
parts: «HC-SR04 ultrasonik algılayıcı¦HC-SR04 ultrasonic sensor»
wiring: «VCC → 5V, GND → GND, TRIG → pin 4, ECHO → pin 2¦VCC → 5V, GND → GND, TRIG → pin 4, ECHO → pin 2»
about: «pulseIn() ölçüm bitene kadar programı durdurur; 4 metrede bu 23 ms eder. ATmega4809'da ise pinin değişimi, olay sistemiyle programa uğramadan TCB2 zamanlayıcısına gider ve zamanlayıcı darbenin süresini kendisi yazar. loop() yalnız sonucu alır; kesmeler ölçümü bozamaz.¦pulseIn() stops the program until the measurement is over; at 4 metres that is 23 ms. In the ATmega4809 the change on the pin travels through the event system straight to timer TCB2, and the timer writes down the length of the pulse by itself. loop() only picks up the result, and interrupts cannot spoil it.»
try: «“bos tur” sayısı, ölçüm sürerken loop() kaç kez döndüğünü gösterir. Aynı işi pulseIn() ile yapıp bu sayıyı karşılaştır.¦The number of “free rounds” shows how often loop() ran during the measurement. Do the same with pulseIn() and compare the number.»
---
const int TRIG = 4, ECHO = 2;  // «Pin 2, iki kartta da çipin PA0 ucudur.¦Pin 2 is PA0 of the chip on both boards.»

void setup() {
  Serial.begin(115200);
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);

  EVSYS.CHANNEL0 = EVSYS_GENERATOR_PORT0_PIN0_gc;  // «0. kanalın kaynağı: PA0 pini¦Source of channel 0: pin PA0»
  EVSYS.USERTCB2 = EVSYS_CHANNEL_CHANNEL0_gc;      // «Dinleyen: TCB2¦Listener: TCB2»

  TCB2.CTRLA = 0;
  TCB2.CTRLB = TCB_CNTMODE_PW_gc;  // «Yükselen kenarda sıfırdan başla, düşen kenarda yaz.¦Start from zero at the rising edge, store at the falling edge.»
  TCB2.EVCTRL = TCB_CAPTEI_bm;
  TCB2.CTRLA = TCB_CLKSEL_CLKTCA_gc | TCB_ENABLE_bm;  // «Saniyede 250.000 adım: 4 µs¦250,000 steps per second: 4 µs»
}

void loop() {
  static unsigned long «an¦since» = 0, «bosTur¦rounds» = 0;
  static bool «bekleniyor¦waiting» = false;
  «bosTur¦rounds»++;

  if (TCB2.INTFLAGS & TCB_CAPT_bm) {
    unsigned int «adim¦steps» = TCB2.CCMP;  // «Okuyunca bayrak iner.¦Reading it lowers the flag.»
    if («bekleniyor¦waiting») {
      «bekleniyor¦waiting» = false;
      if («adim¦steps» > 6000) {  // «24 ms'den uzun darbe: algılayıcı yankı duymadı.¦A pulse longer than 24 ms: the sensor heard no echo.»
        Serial.println("«yanki yok¦no echo»");
      } else {
        // «Ses havada 0,343 mm/µs ilerler ve yolu iki kez gider.¦Sound travels 0.343 mm/µs in air and covers the way twice.»
        float mm = «adim¦steps» * 4 * 0.343 / 2;
        Serial.print(mm / 10, 1);
        Serial.print(" cm, «bos tur¦free rounds»: ");
        Serial.println(«bosTur¦rounds»);
      }
    }
  }

  if (millis() - «an¦since» >= 200) {
    if («bekleniyor¦waiting») Serial.println("«yanki yok¦no echo»");
    «an¦since» = millis();
    «bosTur¦rounds» = 0;
    «bekleniyor¦waiting» = true;
    digitalWrite(TRIG, HIGH);
    delayMicroseconds(10);
    digitalWrite(TRIG, LOW);
  }
}
