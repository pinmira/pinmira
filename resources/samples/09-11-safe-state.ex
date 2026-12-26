name: «Guvenli_Durum¦Safe_State»
title: «Hata kodları ve güvenli durum¦Error codes and the safe state»
cat: design
boards: avr
parts: «10 kΩ potansiyometre (algılayıcı yerine), LED ve 220 Ω direnç (ısıtıcı yerine), düğme¦10 kΩ potentiometer (instead of a sensor), LED and 220 Ω resistor (instead of a heater), push button»
wiring: «Potansiyometrenin uçları 5V ve GND, ortası A0. Pin 8 → direnç → LED → GND. Pin 2 → düğme → GND¦Potentiometer ends to 5V and GND, middle to A0. Pin 8 → resistor → LED → GND. Pin 2 → button → GND»
about: «Algılayıcı kablosu koparsa ısıtıcı açık kalmamalıdır. Her hata tek bir kapıdan geçer: çıkış kapanır, hata kodu kart üstündeki LED ile sayılır ve sorun bitse bile program düğmeyle onay bekler.¦When the sensor wire breaks, the heater must not stay on. Every error goes through one door: the output switches off, the LED on the board counts out the error code, and even after the fault is gone the program waits for the button.»
try: «Potansiyometreyi bir uca kadar çevir: kopuk kablo sanılır. Geri çevir; ısıtıcı ancak düğmeye basınca yeniden çalışır.¦Turn the knob all the way to one end: it is taken for a broken wire. Turn it back; the heater only works again after a press of the button.»
---
enum «Hata¦Error» : byte { «YOK¦NONE», «KABLO_KOPUK¦WIRE_OPEN», «KISA_DEVRE¦WIRE_SHORT», «COK_SICAK¦TOO_HOT» };
const char *const «METIN¦TEXT»[] = {"«sorun yok¦no error»", "«algilayici kablosu kopuk¦sensor wire is open»", "«algilayici kisa devre¦sensor is shorted»", "«cok sicak¦too hot»"};

const int «ISITICI¦HEATER» = 8, «DUGME¦BUTTON» = 2;
«Hata¦Error» «hata¦error» = «YOK¦NONE»;

// «Ölçüm değeri değil hata kodu döner; değer ikinci yoldan gelir. Böylece kimse bozuk değeri doğru sanmaz.¦Returns an error code, not the value; the value comes the other way. So nobody mistakes a bad value for a good one.»
«Hata¦Error» «olc¦measure»(int &«sicaklik¦temperature») {
  int «okuma¦reading» = analogRead(A0);
  if («okuma¦reading» > 1015) return «KABLO_KOPUK¦WIRE_OPEN»;  // «Pull-up direnci boştaki ucu yukarı çeker.¦The pull-up lifts an open wire to the top.»
  if («okuma¦reading» < 8) return «KISA_DEVRE¦WIRE_SHORT»;
  «sicaklik¦temperature» = map(«okuma¦reading», 0, 1023, 0, 120);
  return «sicaklik¦temperature» > 100 ? «COK_SICAK¦TOO_HOT» : «YOK¦NONE»;
}

void «hataVer¦fail»(«Hata¦Error» «yeni¦code») {
  digitalWrite(«ISITICI¦HEATER», LOW);  // «Önce güvenli duruma geç, sonra haber ver.¦First make it safe, then report.»
  if («hata¦error» != «YOK¦NONE») return;     // «İlk hata saklanır; sonrakiler çoğu zaman onun sonucudur.¦Keep the first error; the later ones are often caused by it.»
  «hata¦error» = «yeni¦code»;
  Serial.print("«HATA¦ERROR» ");
  Serial.print(«yeni¦code»);
  Serial.print(": ");
  Serial.println(«METIN¦TEXT»[«yeni¦code»]);
}

// «Hata kodu kadar kısa yanış, sonra uzun ara. Bilgisayar bağlı değilken de okunur.¦As many short flashes as the error code, then a long gap. Readable without a computer.»
void «koduYak¦flashCode»() {
  unsigned long t = millis() % (300UL * «hata¦error» + 1000);
  digitalWrite(LED_BUILTIN, «hata¦error» != «YOK¦NONE» && t < 300UL * «hata¦error» && t % 300 < 150);
}

void setup() {
  digitalWrite(«ISITICI¦HEATER», LOW);  // «Pin çıkış olmadan önce seviyesi bellidir.¦The level is set before the pin becomes an output.»
  pinMode(«ISITICI¦HEATER», OUTPUT);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(A0, INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  static byte «ustUste¦inRow» = 0;
  static unsigned long «son¦last» = 0;
  «koduYak¦flashCode»();
  if (millis() - «son¦last» < 100) return;
  «son¦last» = millis();

  int «sicaklik¦temperature» = 0;
  «Hata¦Error» «sonuc¦result» = «olc¦measure»(«sicaklik¦temperature»);
  if («sonuc¦result» != «YOK¦NONE») {
    if (++«ustUste¦inRow» >= 3) {  // «Tek bozuk ölçüm parazit olabilir, üçü değil.¦One bad reading may be noise, three are not.»
      «ustUste¦inRow» = 3;
      «hataVer¦fail»(«sonuc¦result»);
    }
    return;
  }
  «ustUste¦inRow» = 0;
  if («hata¦error» != «YOK¦NONE») {
    if (digitalRead(«DUGME¦BUTTON») == HIGH) return;
    «hata¦error» = «YOK¦NONE»;
    Serial.println("«onaylandi, yeniden calisiyor¦confirmed, running again»");
  }
  // «50 °C altında aç, 55 °C üstünde kapat.¦On below 50 °C, off above 55 °C.»
  if («sicaklik¦temperature» < 50) digitalWrite(«ISITICI¦HEATER», HIGH);
  if («sicaklik¦temperature» > 55) digitalWrite(«ISITICI¦HEATER», LOW);
}
