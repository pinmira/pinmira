name: «Firin_Termometresi¦Oven_Thermometer»
title: «Fırın sıcaklığı: K tipi termokupl (MAX6675, MAX31855)¦Oven temperature: K-type thermocouple (MAX6675, MAX31855)»
cat: sensors
parts: «MAX6675 modülü ve K tipi termokupl probu (MAX31855 de olur)¦MAX6675 module with a K-type thermocouple probe (a MAX31855 works, too)»
wiring: «SO (DO) → pin 14 (Uno'da A0), CS → pin 5, SCK (CLK) → pin 4, VCC → 5V (3,3 V'luk kartta 3.3V), GND → GND. MAX31855 yalnız 3,3 V'luktur: 5 V kartta regülatörlü ve seviye çeviricili modül seç. Probun + ve - uçlarını karıştırma.¦SO (DO) → pin 14 (A0 on an Uno), CS → pin 5, SCK (CLK) → pin 4, VCC → 5V (3.3V on a 3.3 V board), GND → GND. A MAX31855 works with 3.3 V only: on a 5 V board choose a module with regulator and level shifter. Do not swap the + and - ends of the probe.»
about: «DHT ya da DS18B20 fırın sıcaklığına dayanmaz; iki ayrı metalin ucundan yapılan termokupl ise 1000 °C'yi görür. Ürettiği gerilim çok küçüktür (derece başına 41 µV) ve yalnız iki ucun sıcaklık farkını anlatır; çip bunu büyütür, kendi sıcaklığını ekler ve derece olarak yollar. Kopuk prob “0 derece” gibi okunmasın diye hata biti her seferinde denetlenir.¦A DHT or DS18B20 would not survive an oven; a thermocouple, two different metals joined at the tip, can take 1000 °C. Its voltage is tiny (41 µV per degree) and only tells the difference between its two ends; the chip amplifies it, adds its own temperature and sends degrees. The fault bit is checked every time, so that a broken probe never reads as “0 degrees”.»
try: «Probu kaynayan suya koy: deniz kıyısında 100 °C'ye ne kadar yakın? Uçlarını ters bağla: ısıttıkça değer düşer. HEDEF değerini 60 yap ve bir çayın içme sıcaklığına inmesini bekle.¦Put the probe into boiling water: how close to 100 °C is it at sea level? Swap its two ends: the value falls as it gets hotter. Set TARGET to 60 and wait until your tea is ready to drink.»
---
const int SO_PIN = 14, CS_PIN = 5, SCK_PIN = 4;
const bool MAX31855 = false;
const float «HEDEF¦TARGET» = 180;  // «°C; geçilince ve geri inilince haber verir.¦°C; tells you when it is passed, up or down.»

// «Çip yalnız konuşur, dinlemez: MOSI teli yoktur. Her saatte bir bit okunur, en değerlisi önce.¦The chip only talks and never listens, so there is no MOSI wire. One bit per clock, the highest first.»
uint32_t «oku¦readBits»(byte n) {
  uint32_t v = 0;
  digitalWrite(CS_PIN, LOW);
  delayMicroseconds(1);
  while (n--) {
    v = v << 1 | digitalRead(SO_PIN);  // «İlk bit CS inince hazırdır; sonrakiler saatin inen kenarında gelir.¦The first bit is ready when CS goes low, the next ones come at the falling edge of the clock.»
    digitalWrite(SCK_PIN, HIGH);
    delayMicroseconds(1);
    digitalWrite(SCK_PIN, LOW);
    delayMicroseconds(1);
  }
  digitalWrite(CS_PIN, HIGH);  // «Yeni ölçüm şimdi başlar ve en çok 0,22 saniye sürer. Daha sık sorarsan ölçüm hiç bitmez.¦The next measurement starts now and takes up to 0.22 seconds. If you ask more often, it never gets finished.»
  return v;
}

// «Hata varsa nedenini, yoksa nullptr döndürür.¦Returns the reason for a fault, or nullptr.»
const char *«olc¦measure»(float &«derece¦degrees») {
  if (MAX31855) {
    uint32_t v = «oku¦readBits»(32);
    if (v == 0 || v == 0xFFFFFFFF) return "«cip cevap vermiyor¦the chip does not answer»";
    if (v & 1) return "«prob kopuk¦probe is open»";
    if (v & 2) return "«prob GND'ye degiyor¦probe touches GND»";
    if (v & 4) return "«prob beslemeye degiyor¦probe touches the supply»";
    «derece¦degrees» = ((int32_t)v >> 18) / 4.0;  // «Üst 14 bit, işaretli, çeyrek derece¦Upper 14 bits, signed, quarter degrees»
  } else {
    uint16_t v = «oku¦readBits»(16);
    if (v & 0x8002) return "«cip cevap vermiyor¦the chip does not answer»";  // «Bit 15 ve bit 1 bu çipte hep 0'dır.¦Bits 15 and 1 are always 0 on this chip.»
    if (v & 4) return "«prob kopuk¦probe is open»";
    «derece¦degrees» = (v >> 3) / 4.0;
  }
  return nullptr;
}

void setup() {
  Serial.begin(115200);
  pinMode(CS_PIN, OUTPUT);
  digitalWrite(CS_PIN, HIGH);
  pinMode(SCK_PIN, OUTPUT);
  pinMode(SO_PIN, INPUT_PULLUP);  // «Tel koptuysa hep 1 okunur ve hata olarak yakalanır.¦If the wire is loose, it reads 1 all the time and is caught as a fault.»
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  static float «onceki¦before» = NAN;
  static bool «ustunde¦above» = false;
  delay(1000);
  float t = 0;
  if (const char *«neden¦reason» = «olc¦measure»(t)) {
    Serial.println(«neden¦reason»);
    «onceki¦before» = NAN;
    return;
  }
  Serial.print("«derece¦degrees»:");
  Serial.print(t, 2);
  if (!isnan(«onceki¦before»)) {
    Serial.print(" «dakikada¦per_minute»:");
    Serial.print((t - «onceki¦before») * 60, 0);
  }
  Serial.println();
  «onceki¦before» = t;

  bool «simdi¦now» = «ustunde¦above» ? t > «HEDEF¦TARGET» - 3 : t >= «HEDEF¦TARGET»;  // «3 derecelik boşluk haberin yinelenmesini önler.¦A gap of 3 degrees keeps the message from repeating.»
  if («simdi¦now» != «ustunde¦above») Serial.println(«simdi¦now» ? "«HEDEFE ULASTI¦TARGET REACHED»" : "«hedefin altina indi¦below the target again»");
  «ustunde¦above» = «simdi¦now»;
  digitalWrite(LED_BUILTIN, «ustunde¦above» ? HIGH : LOW);
}
