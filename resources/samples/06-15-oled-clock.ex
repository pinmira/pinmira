name: «OLED_Ibreli_Saat¦OLED_Analog_Clock»
title: «OLED ekranda ibreli saat¦Clock with hands on an OLED»
cat: display
boards: avr
lib: Adafruit SSD1306, Adafruit GFX Library
parts: «128×64 I2C OLED ekran (SSD1306)¦128×64 I2C OLED display (SSD1306)»
wiring: «VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (Uno'da A4 ve A5)¦VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (A4 and A5 on an Uno)»
about: «İbrenin ucu sinüs ve kosinüsle bulunur: açı her saniye bir turun 1/60'ı kadar büyür, sinüs yatay, kosinüs dikey uzaklığı verir. Saat, programın derlendiği andan başlar; pilli bir saat modülü olmadığı için birkaç dakikada bir saniye kayabilir.¦Sine and cosine give the tip of a hand: the angle grows by 1/60 of a turn each second, sine is the horizontal distance and cosine the vertical one. The clock starts at the moment the program was compiled; without a clock module it may drift by a second every few minutes.»
try: «Monitörden 14:30:00 gönder ve saati ayarla. Sonra saniye ibresini kaldırıp yerine ekranın kenarında dönen bir nokta çiz.¦Set the clock by sending 14:30:00 from the monitor. Then replace the second hand with a dot that runs along the edge.»
---
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <Wire.h>

const byte «ADRES¦ADDRESS» = 0x3C;
const int X = 32, Y = 32, R = 31;  // «Kadranın ortası ve yarıçapı¦Centre and radius of the face»
Adafruit_SSD1306 «ekran¦display»(128, 64, &Wire, -1);
long «kayma¦offset» = 0;  // «Saniye: günün saati = açılıştan beri geçen süre + bu¦Seconds: time of day = time since the start + this»

// «"14:30:00" biçimini günün saniyesine çevirir; bozuksa -1¦Turns "14:30:00" into the second of the day; -1 if it is not valid»
long «saatCoz¦parseTime»(const char *s) {
  if (strlen(s) < 8 || s[2] != ':' || s[5] != ':') return -1;
  int h = atoi(s), m = atoi(s + 3), «sn¦sec» = atoi(s + 6);
  if (h > 23 || m > 59 || «sn¦sec» > 59) return -1;
  return h * 3600L + m * 60 + «sn¦sec»;
}

// «oran: 0 ile 1 arasında bir tur, 0 saat 12 yönü. Ekranda y aşağı doğru büyür, bu yüzden eksi.¦share: 0 to 1 is one turn, 0 points to 12 o'clock. On the screen y grows downwards, hence the minus.»
void «cizgi¦ray»(float «oran¦share», int «ic¦inner», int «dis¦outer») {
  float s = sin(TWO_PI * «oran¦share»), c = cos(TWO_PI * «oran¦share»);
  «ekran¦display».drawLine(X + round(s * «ic¦inner»), Y - round(c * «ic¦inner»), X + round(s * «dis¦outer»), Y - round(c * «dis¦outer»), SSD1306_WHITE);
}

void «ciz¦draw»(long t) {
  «ekran¦display».clearDisplay();
  «ekran¦display».drawCircle(X, Y, R, SSD1306_WHITE);
  for (int i = 0; i < 12; i++) «cizgi¦ray»(i / 12.0, i % 3 ? R - 3 : R - 6, R - 1);

  «cizgi¦ray»(t % 43200 / 43200.0, 0, 15);  // «Akrep: 12 saatte bir tur, dakikayla birlikte yavaşça ilerler.¦Hour hand: one turn in 12 hours, it creeps along with the minutes.»
  «cizgi¦ray»(t % 3600 / 3600.0, 0, 24);    // «Yelkovan¦Minute hand»
  «cizgi¦ray»(t % 60 / 60.0, 0, 28);        // «Saniye¦Seconds»

  char «yazi¦text»[9];
  snprintf(«yazi¦text», sizeof(«yazi¦text»), "%02d:%02d", (int)(t / 3600 % 24), (int)(t / 60 % 60));
  «ekran¦display».setCursor(80, 20);
  «ekran¦display».print(«yazi¦text»);
  snprintf(«yazi¦text», sizeof(«yazi¦text»), "%02d", (int)(t % 60));
  «ekran¦display».setCursor(90, 34);
  «ekran¦display».print(«yazi¦text»);
  «ekran¦display».display();
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
  «kayma¦offset» = «saatCoz¦parseTime»(__TIME__);  // «Derleyici buraya derleme saatini yazar.¦The compiler puts the time of the build here.»
  while (true) {
    Wire.beginTransmission(«ADRES¦ADDRESS»);
    if (Wire.endTransmission() == 0) break;
    Serial.println(F("«0x3C adresinde ekran yok: SDA, SCL ve beslemeyi kontrol et¦No display at 0x3C: check SDA, SCL and power»"));
    delay(2000);
  }
  if (!«ekran¦display».begin(SSD1306_SWITCHCAPVCC, «ADRES¦ADDRESS»)) {
    Serial.println(F("«Bellek yetmedi¦Not enough memory»"));
    while (true) delay(1000);
  }
  «ekran¦display».setTextColor(SSD1306_WHITE);
}

void loop() {
  static long «onceki¦last» = -1;
  long t = («kayma¦offset» + millis() / 1000) % 86400;
  if (t != «onceki¦last») «ciz¦draw»(«onceki¦last» = t);

  if (!Serial.available()) return;
  char «satir¦line»[12];
  «satir¦line»[Serial.readBytesUntil('\n', «satir¦line», sizeof(«satir¦line») - 1)] = 0;
  long «yeni¦next» = «saatCoz¦parseTime»(«satir¦line»);
  if («yeni¦next» < 0) {
    Serial.println(F("«14:30:00 gibi yaz¦Write it like 14:30:00»"));
    return;
  }
  «kayma¦offset» = («yeni¦next» - (long)(millis() / 1000) % 86400 + 86400) % 86400;
  Serial.println(F("«saat ayarlandi¦clock set»"));
}
