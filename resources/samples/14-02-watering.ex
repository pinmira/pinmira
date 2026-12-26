name: «Bitki_Sulama¦Plant_Watering»
title: «Korumalı bitki sulama¦Plant watering with pump protection»
cat: projects
parts: «Kapasitif toprak nemi algılayıcısı, küçük su pompası ve beslemesi, IRLZ44N MOSFET, 1N5819 diyot, 220 Ω ve 10 kΩ direnç, düğme¦Capacitive soil moisture sensor, small water pump and its supply, IRLZ44N MOSFET, 1N5819 diode, 220 Ω and 10 kΩ resistor, button»
wiring: «Algılayıcı: VCC → 5V, GND → GND, AOUT → A0. Pompa: besleme + → pompa → MOSFET D; S → GND; pin 7 → 220 Ω → G; 10 kΩ G ile GND arasında; diyot pompaya paralel, çizgili ucu + tarafında. Pompanın ayrı beslemesinin ve kartın GND'leri birleşik. Pin 2 → düğme → GND¦Sensor: VCC → 5V, GND → GND, AOUT → A0. Pump: supply + → pump → MOSFET D; S → GND; pin 7 → 220 Ω → G; 10 kΩ between G and GND; diode across the pump, striped end to +. Connect the GND of the separate pump supply and the board. Pin 2 → button → GND»
about: «Az su verir, toprağın suyu çekmesini bekler ve yeniden ölçer. Üç denemeden sonra toprak hâlâ kuruysa depo boştur ya da hortum çıkmıştır: pompa kuru çalışıp yanmasın, oda da su altında kalmasın diye durur ve seni bekler.¦Gives a little water, waits for it to soak in and measures again. If the soil is still dry after three tries, the tank is empty or the hose came off: it stops and waits for you, so the pump does not run dry and the room is not flooded.»
try: «Algılayıcıyı havada tut ve üç denemeden sonra durduğunu gör. Sonra KURU değerini kendi toprağına göre ayarla ve BEKLEME'yi 600000 (10 dakika) yap.¦Hold the sensor in the air and see it stop after three tries. Then set DRY for your own soil and SOAK to 600000 (10 minutes).»
---
const int «POMPA¦PUMP» = 7, «DUGME¦BUTTON» = 2;
const int «KURU¦DRY» = 450;  // «Bu değerin üstü kuru: kapasitif algılayıcıda kuru toprak büyük sayı verir.¦Above this it is dry: with a capacitive sensor, dry soil gives a large number.»
const unsigned long «SULAMA¦WATER» = 1500, «BEKLEME¦SOAK» = 3000;  // «ms, denemek için kısa¦ms, short for testing»
const int «EN_COK¦MAX_TRIES» = 3;

enum «Durum¦State» { «IZLIYOR¦WATCHING», «SULUYOR¦WATERING», «EMIYOR¦SOAKING», «ARIZA¦FAULT» };
«Durum¦State» «durum¦state» = «IZLIYOR¦WATCHING»;
unsigned long «giris¦entered» = 0;
int «deneme¦tries» = 0;

void «gec¦enter»(«Durum¦State» «yeni¦next», const char *«yazi¦text») {
  «durum¦state» = «yeni¦next»;
  «giris¦entered» = millis();
  Serial.print(analogRead(A0));
  Serial.print("  ");
  Serial.println(«yazi¦text»);
}

void setup() {
  pinMode(«POMPA¦PUMP», OUTPUT);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  unsigned long t = millis() - «giris¦entered»;
  bool «kuru¦dry» = analogRead(A0) > «KURU¦DRY»;

  switch («durum¦state») {
    case «IZLIYOR¦WATCHING»:
      if (!«kuru¦dry») {
        «deneme¦tries» = 0;  // «Su toprağa ulaştı; sayaç yeniden başlar.¦The water has reached the soil; start counting again.»
      } else if (t >= 1000) {
        if («deneme¦tries» >= «EN_COK¦MAX_TRIES») {
          «gec¦enter»(«ARIZA¦FAULT», "«DURDU: toprak islanmiyor. Depoyu ve hortumu kontrol et, dugmeye bas¦STOPPED: the soil stays dry. Check tank and hose, then press the button»");
        } else {
          «deneme¦tries»++;
          «gec¦enter»(«SULUYOR¦WATERING», "«toprak kuru, pompa acik¦soil is dry, pump on»");
        }
      }
      break;
    case «SULUYOR¦WATERING»:  // «Süre sınırı algılayıcıya bakmaz: algılayıcı bozulsa da pompa durur.¦The time limit does not ask the sensor: the pump stops even if the sensor fails.»
      if (t >= «SULAMA¦WATER») «gec¦enter»(«EMIYOR¦SOAKING», "«pompa kapali, su emiliyor¦pump off, water is soaking in»");
      break;
    case «EMIYOR¦SOAKING»:
      if (t >= «BEKLEME¦SOAK») «gec¦enter»(«IZLIYOR¦WATCHING», "«yeniden olcuyorum¦measuring again»");
      break;
    case «ARIZA¦FAULT»:
      if (digitalRead(«DUGME¦BUTTON») == LOW) {
        «deneme¦tries» = 0;
        «gec¦enter»(«IZLIYOR¦WATCHING», "«onaylandi¦confirmed»");
      }
      break;
  }

  // «Pompayı yalnız bu satır açar; unutulmuş bir “kapat” olamaz.¦Only this line switches the pump on, so no “off” can be forgotten.»
  digitalWrite(«POMPA¦PUMP», «durum¦state» == «SULUYOR¦WATERING» ? HIGH : LOW);
  digitalWrite(LED_BUILTIN, «durum¦state» == «ARIZA¦FAULT» && millis() % 400 < 200 ? HIGH : LOW);
}
