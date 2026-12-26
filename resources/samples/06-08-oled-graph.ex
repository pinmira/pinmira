name: «OLED_Canli_Grafik¦OLED_Live_Graph»
title: «OLED ekranda canlı grafik¦Live graph on an OLED»
cat: display
boards: avr
lib: Adafruit SSD1306, Adafruit GFX Library
parts: «128×64 I2C OLED ekran (SSD1306), potansiyometre ya da analog bir algılayıcı¦128×64 I2C OLED display (SSD1306), potentiometer or any analog sensor»
wiring: «VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (Uno'da A4 ve A5). Potansiyometrenin ortası → A0, iki ucu 5V ve GND¦VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (A4 and A5 on an Uno). Middle of the potentiometer → A0, ends to 5V and GND»
about: «Son 128 ölçüm bir halka bellekte durur: yenisi en eskisinin üstüne yazılır, hiçbir şey kaydırılmaz. Grafik, görünen en küçük ve en büyük değere göre kendini ölçekler.¦The last 128 readings are kept in a ring: the new one replaces the oldest and nothing has to be moved. The graph scales itself to the smallest and largest value on the screen.»
try: «Potansiyometreyi çok az oynat: ölçek daraldığı için küçük değişim de görünür. Sonra memset satırında ilk değer olarak 0 yaz: ekran dolana kadar ölçek 0'dan başlar.¦Turn the potentiometer only a little: the scale gets finer and small changes show. Then use 0 as the first value in the memset line: until the screen is full, the scale starts at 0.»
---
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>
#include <Wire.h>

const byte «ADRES¦ADDRESS» = 0x3C;
const int N = 128, «UST¦TOP» = 10, «ALT¦BOTTOM» = 63;
Adafruit_SSD1306 «ekran¦display»(N, 64, &Wire, -1);
byte «olcum¦sample»[N];  // «Bellek az: 0-1023 yerine 0-255 sakla.¦Memory is short: keep 0 to 255 instead of 0 to 1023.»
int «sira¦next» = 0;      // «Hem bir sonraki yer hem de en eski ölçüm¦The next place to write and also the oldest reading»

void setup() {
  Serial.begin(115200);
  Wire.begin();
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
  memset(«olcum¦sample», analogRead(A0) / 4, N);
}

void loop() {
  «olcum¦sample»[«sira¦next»] = analogRead(A0) / 4;
  «sira¦next» = («sira¦next» + 1) % N;

  int «enAz¦low» = 255, «enCok¦high» = 0;
  for (byte v : «olcum¦sample») {
    if (v < «enAz¦low») «enAz¦low» = v;
    if (v > «enCok¦high») «enCok¦high» = v;
  }
  int «aralik¦range» = max(8, «enCok¦high» - «enAz¦low»);  // «Çok daralırsa yalnız titreme görünür.¦Any finer and you would only see jitter.»

  «ekran¦display».clearDisplay();
  «ekran¦display».setCursor(0, 0);
  «ekran¦display».print(«enAz¦low» * 4);
  «ekran¦display».print(F(" - "));
  «ekran¦display».print(«enCok¦high» * 4);

  int «oncekiY¦lastY» = 0;
  for (int x = 0; x < N; x++) {
    int v = «olcum¦sample»[(«sira¦next» + x) % N];  // «En eskiden başla: o solda durur.¦Start with the oldest one: it belongs on the left.»
    int y = «ALT¦BOTTOM» - (v - «enAz¦low») * («ALT¦BOTTOM» - «UST¦TOP») / «aralik¦range»;
    if (x > 0) «ekran¦display».drawLine(x - 1, «oncekiY¦lastY», x, y, SSD1306_WHITE);
    «oncekiY¦lastY» = y;
  }
  «ekran¦display».display();
}
