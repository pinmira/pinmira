name: «Olay_Kuyrugu¦Event_Queue»
title: «Olay kuyruğu¦Event queue»
cat: design
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Düğme, saat ve seri port yalnız “şu oldu” der ve bunu kuyruğa koyar. Ne yapılacağına tek bir yer sırayla karar verir; yeni bir kaynak eklemek diğerlerini bozmaz.¦The button, the clock and the serial port only report what happened and put it into a queue. A single place decides, one by one, what to do about it, so adding a source does not disturb the others.»
try: «Düğmeye basınca LED iki saniye yanar. Monitörden bir harf gönder: aynı olay kuyruğa seri porttan da girer.¦The button lights the LED for two seconds. Send a letter from the monitor: the same event then comes from the serial port.»
---
#ifndef LED_BUILTIN
#define LED_BUILTIN 2  // «Bazı ESP32 kartlarında tanımlı değildir.¦Some ESP32 boards do not define it.»
#endif

enum «Tur¦Kind» : byte { «BASILDI¦PRESSED», «BIRAKILDI¦RELEASED», «HARF¦LETTER», «ISIK_BITTI¦LIGHT_OVER» };
struct «Olay¦Event» {
  «Tur¦Kind» «tur¦kind»;
  int «deger¦value»;
};

const int «DUGME¦BUTTON» = 2;
const byte N = 8;
«Olay¦Event» «kuyruk¦queue»[N];
byte «ilk¦first» = 0, «sayi¦count» = 0;
unsigned int «kayip¦lost» = 0;
unsigned long «isikBasi¦lightStart»;

void «koy¦put»(«Tur¦Kind» «tur¦kind», int «deger¦value» = 0) {
  if («sayi¦count» == N) {
    «kayip¦lost»++;  // «Dolu kuyruk eskinin üstüne yazmaz.¦A full queue does not overwrite older events.»
    return;
  }
  «kuyruk¦queue»[(«ilk¦first» + «sayi¦count»++) % N] = {«tur¦kind», «deger¦value»};
}

bool «al¦take»(«Olay¦Event» &«olay¦event») {
  if («sayi¦count» == 0) return false;
  «olay¦event» = «kuyruk¦queue»[«ilk¦first»];
  «ilk¦first» = («ilk¦first» + 1) % N;
  «sayi¦count»--;
  return true;
}

// «Kaynaklar: yalnız fark eder ve bildirirler.¦The sources: they only notice and report.»
void «dugmeyeBak¦watchButton»() {
  static bool «onceki¦last» = false;
  static unsigned long «an¦since» = 0;
  bool «basili¦pressed» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («basili¦pressed» == «onceki¦last» || millis() - «an¦since» < 20) return;
  «onceki¦last» = «basili¦pressed»;
  «an¦since» = millis();
  «koy¦put»(«basili¦pressed» ? «BASILDI¦PRESSED» : «BIRAKILDI¦RELEASED»);
}
void «saateBak¦watchClock»() {
  if (digitalRead(LED_BUILTIN) == HIGH && millis() - «isikBasi¦lightStart» >= 2000) «koy¦put»(«ISIK_BITTI¦LIGHT_OVER»);
}
void «porttanAl¦watchSerial»() {
  if (Serial.available()) «koy¦put»(«HARF¦LETTER», Serial.read());
}

// «Kararlar: ne olunca ne yapılacağı yalnız burada yazar.¦The decisions: what to do about each event is written only here.»
void «isle¦handle»(const «Olay¦Event» &«olay¦event») {
  switch («olay¦event».«tur¦kind») {
    case «HARF¦LETTER»:
      if («olay¦event».«deger¦value» < ' ') break;  // «Satır sonunu geç.¦Skip the end of the line.»
      Serial.print("«harf¦letter» ");
      Serial.println((char)«olay¦event».«deger¦value»);
      «koy¦put»(«BASILDI¦PRESSED»);  // «Bir olay başka bir olay doğurabilir.¦One event may cause another.»
      break;
    case «BASILDI¦PRESSED»:
      Serial.println("«isik acik¦light on»");
      digitalWrite(LED_BUILTIN, HIGH);
      «isikBasi¦lightStart» = millis();
      break;
    case «BIRAKILDI¦RELEASED»:
      Serial.println("«dugme birakildi¦button released»");
      break;
    case «ISIK_BITTI¦LIGHT_OVER»:
      Serial.println("«isik kapali¦light off»");
      digitalWrite(LED_BUILTIN, LOW);
      break;
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
}

void loop() {
  «dugmeyeBak¦watchButton»();
  «saateBak¦watchClock»();
  «porttanAl¦watchSerial»();
  «Olay¦Event» «olay¦event»;
  while («al¦take»(«olay¦event»)) «isle¦handle»(«olay¦event»);

  static unsigned int «soylenen¦reported» = 0;
  if («kayip¦lost» != «soylenen¦reported») {
    «soylenen¦reported» = «kayip¦lost»;
    Serial.print("«kayip olay¦events lost»: ");
    Serial.println(«kayip¦lost»);
  }
}
