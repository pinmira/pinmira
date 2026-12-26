name: «Adim_Calar¦Step_Player»
title: «Adım listesini bekletmeden oynat¦Play a list of steps without waiting»
cat: design
boards: avr,pico
parts: «2 LED, 2 adet 220 Ω direnç, düğme¦2 LEDs, 2 resistors of 220 Ω, push button»
wiring: «Pin 9 → direnç → LED → GND, pin 10 → direnç → LED → GND, pin 2 → düğme → GND¦Pin 9 → resistor → LED → GND, pin 10 → resistor → LED → GND, pin 2 → button → GND»
about: «Hareketin kendisi bir tablodur: hangi parlaklık, kaç milisaniye. Aynı oynatıcı iki tabloyu aynı anda yürütür; yeni bir hareket için kod değil tablo yazarsın.¦The movement itself is a table: which brightness, for how many milliseconds. One player runs two tables at the same time, and a new movement needs a new table, not new code.»
try: «Düğmeye bas: ikinci LED uyarı tablosunu bir kez oynatır, ilki hiç aksamaz. Kalp tablosuna kendi ritmini yaz.¦Press the button: the second LED plays the alert table once while the first never misses a beat. Write your own rhythm into the heart table.»
---
struct «Adim¦Step» {
  byte «parlaklik¦brightness»;
  unsigned int ms;
};
const «Adim¦Step» «KALP¦HEART»[] = {{255, 80}, {20, 120}, {180, 80}, {0, 720}};
const «Adim¦Step» «UYARI¦ALERT»[] = {{255, 100}, {0, 100}, {255, 100}, {0, 100}, {255, 100}, {0, 300}, {120, 600}, {30, 400}, {0, 0}};

class «Oynatici¦Player» {
 public:
  explicit «Oynatici¦Player»(byte pin) : _pin(pin) {}

  template <size_t N>
  void «baslat¦start»(const «Adim¦Step» (&«tablo¦table»)[N], bool «surekli¦loop») {  // «Tablonun boyunu derleyici sayar.¦The compiler counts the steps.»
    _«tablo¦table» = «tablo¦table»;
    _«boy¦length» = N;
    _«surekli¦loop» = «surekli¦loop»;
    _«sira¦index» = 0;
    _«an¦since» = millis();
    analogWrite(_pin, _«tablo¦table»[0].«parlaklik¦brightness»);
  }

  bool «calisiyor¦running»() const { return _«tablo¦table» != nullptr; }

  void «guncelle¦update»() {
    if (!«calisiyor¦running»() || millis() - _«an¦since» < _«tablo¦table»[_«sira¦index»].ms) return;
    _«an¦since» += _«tablo¦table»[_«sira¦index»].ms;  // «millis() yazılsaydı gecikmeler birikirdi.¦With millis() here, small delays would add up.»
    if (++_«sira¦index» == _«boy¦length») {
      _«sira¦index» = 0;
      if (!_«surekli¦loop») {
        _«tablo¦table» = nullptr;
        return;
      }
    }
    analogWrite(_pin, _«tablo¦table»[_«sira¦index»].«parlaklik¦brightness»);
  }

 private:
  byte _pin;
  const «Adim¦Step» *_«tablo¦table» = nullptr;
  byte _«boy¦length» = 0, _«sira¦index» = 0;
  bool _«surekli¦loop» = false;
  unsigned long _«an¦since» = 0;
};

const int «DUGME¦BUTTON» = 2;
«Oynatici¦Player» «sol¦left»(9), «sag¦right»(10);

void setup() {
  Serial.begin(115200);
  pinMode(9, OUTPUT);
  pinMode(10, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  «sol¦left».«baslat¦start»(«KALP¦HEART», true);
}

void loop() {
  «sol¦left».«guncelle¦update»();
  «sag¦right».«guncelle¦update»();
  if (digitalRead(«DUGME¦BUTTON») == LOW && !«sag¦right».«calisiyor¦running»()) {
    «sag¦right».«baslat¦start»(«UYARI¦ALERT», false);
    Serial.println("«uyari oynuyor¦playing the alert»");
  }
}
