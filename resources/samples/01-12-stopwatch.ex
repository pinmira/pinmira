name: «Kronometre¦Stopwatch»
title: «Kronometre ve tur süresi¦Stopwatch with laps»
cat: basics
parts: «2 düğme¦2 push buttons»
wiring: «Pin 2 → başlat/durdur düğmesi → GND. Pin 3 → tur/sıfırla düğmesi → GND¦Pin 2 → start/stop button → GND. Pin 3 → lap/reset button → GND»
about: «Program saniye saymaz, iki saat değerinin farkını alır. Bu yüzden başka işlerle ne kadar oyalanırsa oyalansın süre doğru çıkar.¦The program does not count seconds; it takes the difference between two clock values. So the time is right however busy the program is.»
try: «D2 ile başlat, birkaç kez D3'e bas: her turun kendi süresi yazılır. D2 ile durdurunca D3 sıfırlar.¦Start with D2 and press D3 a few times: each lap gets its own time. After stopping with D2, D3 resets.»
---
const int «BASLAT¦START» = 2, «TUR¦LAP» = 3;

bool «calisiyor¦running» = false;
unsigned long «baslangic¦startedAt» = 0;  // «Son başlatma anı¦Moment of the last start»
unsigned long «onceki¦before» = 0;     // «Daha önceki çalışmaların toplamı¦Sum of the earlier runs»
unsigned long «turBasi¦lapStart» = 0;

unsigned long «sure¦elapsed»() {
  return «onceki¦before» + («calisiyor¦running» ? millis() - «baslangic¦startedAt» : 0);
}

// «Yalnız basıldığı an true verir; 30 ms içindeki titremeyi saymaz.¦True only at the moment of the press; ignores bounce within 30 ms.»
bool «basildi¦pressed»(int pin, bool &«basili¦held», unsigned long &«an¦since») {
  bool «simdi¦now» = digitalRead(pin) == LOW;
  if («simdi¦now» == «basili¦held» || millis() - «an¦since» < 30) return false;
  «basili¦held» = «simdi¦now»;
  «an¦since» = millis();
  return «simdi¦now»;
}

void «yaz¦show»(const char *«ad¦name», unsigned long ms) {
  char «satir¦line»[32];
  snprintf(«satir¦line», sizeof(«satir¦line»), "%s %02lu:%02lu.%02lu", «ad¦name», ms / 60000, ms / 1000 % 60, ms / 10 % 100);
  Serial.println(«satir¦line»);
}

void setup() {
  Serial.begin(115200);
  pinMode(«BASLAT¦START», INPUT_PULLUP);
  pinMode(«TUR¦LAP», INPUT_PULLUP);
}

void loop() {
  static bool b1 = false, b2 = false;
  static unsigned long t1 = 0, t2 = 0;

  if («basildi¦pressed»(«BASLAT¦START», b1, t1)) {
    if («calisiyor¦running») {
      «onceki¦before» = «sure¦elapsed»();
      «calisiyor¦running» = false;
      «yaz¦show»("«durdu¦stopped»", «onceki¦before»);
    } else {
      «baslangic¦startedAt» = millis();
      «calisiyor¦running» = true;
      Serial.println("«basladi¦started»");
    }
  }
  if («basildi¦pressed»(«TUR¦LAP», b2, t2)) {
    if («calisiyor¦running») {
      unsigned long t = «sure¦elapsed»();
      «yaz¦show»("«tur¦lap»", t - «turBasi¦lapStart»);
      «turBasi¦lapStart» = t;
    } else {
      «onceki¦before» = «turBasi¦lapStart» = 0;
      Serial.println("«sifirlandi¦reset»");
    }
  }
}
