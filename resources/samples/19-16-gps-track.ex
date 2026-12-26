name: «GPS_Yol_Defteri¦GPS_Track_Log»
title: «GPS: ne kadar yol gittim? (izi SD karta yaz)¦GPS: how far have I gone? (track on an SD card)»
cat: projects
boards: avr, megaavr, samd, renesas_uno, pico, esp32
lib: SD
parts: «GPS alıcısı (NEO-6M gibi), istersen seviye çeviricili SD kart modülü ve FAT32 biçimli kart¦GPS receiver (such as a NEO-6M), optionally an SD card module with level shifter and a card formatted as FAT32»
wiring: «GPS: TX → kartın RX'i (Uno R3 ve klasik Nano'da pin 4, ESP32'de 16, Mega'da 19, Pico'da GP1, ötekilerde RX yazan pin), VCC ve GND → modülün istediği gerilim; RX'i boş bırak. SD: CS → pin 5, SCK, MISO, MOSI → kartın SPI pinleri, VCC → 5V (3,3 V'luk kartta 3,3 V modül kullan), GND → GND¦GPS: TX → RX of the board (pin 4 on an Uno R3 or a classic Nano, 16 on an ESP32, 19 on a Mega, GP1 on a Pico, the pin marked RX on the others), VCC and GND → the voltage the module asks for; leave its RX open. SD: CS → pin 5, SCK, MISO, MOSI → the SPI pins of the board, VCC → 5V (on a 3.3 V board use a 3.3 V module), GND → GND»
about: «GPS dururken de birkaç metre gezinir; her noktayı toplarsan masanın üstünde günde kilometreler “yürürsün”. Program ancak hız 3 km/h'yi geçince ve son noktadan 10 m uzaklaşınca bir adım sayar. Enlem ve boylam tam sayı tutulur: Uno'nun float'ı bir metreyi ancak ayırır.¦A GPS wanders by a few metres even when it lies still; if you add up every point, you “walk” kilometres a day on your desk. The program only counts a leg when the speed is above 3 km/h and the last point is more than 10 m away. Latitude and longitude are kept as whole numbers: the float of an Uno can barely tell one metre from the next.»
try: «GPS'siz denemek için monitörden o gönder: örnek bir yürüyüş oynar. Sonra 3 km/h ve 10 m sınırlarının ikisini de 0 yap: masada duran noktalar da yola eklenir. Karttaki IZ.CSV dosyasını bir harita programına aktarabilirsin.¦To try it without a GPS, send o from the monitor: a sample walk is played. Then set both limits, 3 km/h and 10 m, to 0: now the points on the desk count as a walk, too. You can import the file TRACK.CSV from the card into a map program.»
---
#include <SD.h>
#include <SPI.h>

#if defined(ESP32)
#define GPS Serial2
#elif defined(__AVR_ATmega328P__)
#include <SoftwareSerial.h>
SoftwareSerial GPS(4, 3);  // «RX, TX; TX bağlı değil¦RX, TX; TX is not connected»
#else
#define GPS Serial1
#endif
#ifndef FILE_APPEND
#define FILE_APPEND FILE_WRITE
#endif

const int SD_CS = 5;
const float «EN_AZ_HIZ¦MIN_SPEED» = 3, «EN_AZ_YOL¦MIN_LEG» = 10;  // km/h, m
bool «kartVar¦haveCard» = false;

struct «Konum¦Fix» {
  char «saat¦time_»[7], «tarih¦date»[7];  // «ssddss, ggaayy (Greenwich)¦hhmmss, ddmmyy (Greenwich)»
  long lat, lon;                       // «derecenin on milyonda biri: 1 birim = 1 cm¦ten-millionths of a degree: 1 unit = 1 cm»
  float kmh;
};

// «NMEA dereceyi ve dakikayı yan yana yazar: 3825.42200 = 38 derece 25,422 dakika. float kullanmadan çevrilir.¦NMEA writes degrees and minutes together: 3825.42200 = 38 degrees 25.422 minutes. Converted without any float.»
long «derece¦degrees7»(const char *s, char «yon¦side») {
  long «tam¦whole» = atol(s), «kesir¦fraction» = 0;
  const char *p = strchr(s, '.');
  for (byte i = 0; i < 5; i++) «kesir¦fraction» = «kesir¦fraction» * 10 + (p && isdigit(p[1]) ? *++p - '0' : 0);
  long «dakika¦minutes» = «tam¦whole» % 100 * 100000L + «kesir¦fraction»;  // «dakikanın yüz binde biri¦hundred-thousandths of a minute»
  long d = «tam¦whole» / 100 * 10000000L + «dakika¦minutes» * 5 / 3;
  return «yon¦side» == 'S' || «yon¦side» == 'W' ? -d : d;
}

bool «coz¦parse»(char *s, «Konum¦Fix» &k) {
  char *«yildiz¦star» = strchr(s, '*');
  if (s[0] != '$' || !«yildiz¦star») return false;
  byte «toplam¦sum» = 0;
  for (char *p = s + 1; p < «yildiz¦star»; p++) «toplam¦sum» ^= *p;
  if («toplam¦sum» != strtol(«yildiz¦star» + 1, nullptr, 16)) return false;  // «Yolda bozulmuş¦Damaged on the way»
  if (strncmp(s + 3, "RMC", 3) != 0) return false;

  char *«alan¦field»[10] = {s};
  byte n = 1;
  for (char *p = s; *p && n < 10; p++)
    if (*p == ',') {
      *p = 0;
      «alan¦field»[n++] = p + 1;
    }
  if (n < 10 || «alan¦field»[2][0] != 'A') return false;  // «A: konum geçerli, V: henüz yok¦A: position valid, V: none yet»
  snprintf(k.«saat¦time_», sizeof(k.«saat¦time_»), "%.6s", «alan¦field»[1]);
  snprintf(k.«tarih¦date», sizeof(k.«tarih¦date»), "%.6s", «alan¦field»[9]);
  k.lat = «derece¦degrees7»(«alan¦field»[3], «alan¦field»[4][0]);
  k.lon = «derece¦degrees7»(«alan¦field»[5], «alan¦field»[6][0]);
  k.kmh = atof(«alan¦field»[7]) * 1.852;  // «GPS hızı deniz mili ile verir.¦A GPS gives the speed in knots.»
  return true;
}

float «uzaklik¦distance»(const «Konum¦Fix» &a, const «Konum¦Fix» &b) {  // «Kısa yolda Dünya düz sayılabilir: önce tam sayı farkı, sonra float.¦Over a short way the Earth is flat enough: first the whole-number difference, then float.»
  float «kuzey¦north» = (b.lat - a.lat) * 0.0111195;  // «metre¦metres»
  float «dogu¦east» = (b.lon - a.lon) * 0.0111195 * cos(a.lat * 1e-7 * DEG_TO_RAD);
  return sqrt(«kuzey¦north» * «kuzey¦north» + «dogu¦east» * «dogu¦east»);
}

void «koordinat¦coordinate»(char *s, size_t n, long v) {
  snprintf(s, n, "%s%ld.%07ld", v < 0 ? "-" : "", labs(v) / 10000000L, labs(v) % 10000000L);
}

void «isle¦handle»(const «Konum¦Fix» &k) {
  static «Konum¦Fix» «son¦last»;
  static bool «var¦haveLast» = false;
  static float «toplam¦total» = 0;
  float «yol¦leg» = «var¦haveLast» ? «uzaklik¦distance»(«son¦last», k) : 0;
  if («var¦haveLast» && (k.kmh < «EN_AZ_HIZ¦MIN_SPEED» || «yol¦leg» < «EN_AZ_YOL¦MIN_LEG»)) return;
  «toplam¦total» += «yol¦leg»;
  «son¦last» = k;
  «var¦haveLast» = true;

  char «satir¦line»[56], a[14], b[14];
  «koordinat¦coordinate»(a, sizeof(a), k.lat);
  «koordinat¦coordinate»(b, sizeof(b), k.lon);
  snprintf(«satir¦line», sizeof(«satir¦line»), "%s,%s,%s,%s,%ld", k.«tarih¦date», k.«saat¦time_», a, b, lround(«toplam¦total»));
  Serial.println(«satir¦line»);
  if (!«kartVar¦haveCard») return;
  File f = SD.open("/«IZ¦TRACK».CSV", FILE_APPEND);
  if (f) {
    f.println(«satir¦line»);
    f.close();  // «Her satırdan sonra kapat: pil bitse de iz kartta kalır.¦Close it after every line: the track survives a flat battery.»
  }
}

void «al¦receive»(char c) {
  static char «satir¦line»[84];
  static byte n = 0;
  if (c == '$') n = 0;
  if (c != '\r' && c != '\n') {
    if (n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
    return;
  }
  «satir¦line»[n] = 0;
  n = 0;
  «Konum¦Fix» k;
  if («coz¦parse»(«satir¦line», k)) «isle¦handle»(k);
}

// «Üç nokta masada, üçü yürürken, sonuncusu yine dururken¦Three points on the desk, three while walking, the last one standing again»
const char «ORNEK¦SAMPLE»[] PROGMEM =
  "$GNRMC,091500.00,A,3825.42200,N,02708.56800,E,0.22,,241226,,,A*5C\n"
  "$GNRMC,091510.00,A,3825.42308,N,02708.56920,E,0.38,,241226,,,A*5C\n"
  "$GNRMC,091520.00,A,3825.42110,N,02708.56740,E,0.27,,241226,,,A*52\n"
  "$GNRMC,091530.00,A,3825.42980,N,02708.57580,E,2.75,,241226,,,A*58\n"
  "$GNRMC,091540.00,A,3825.44060,N,02708.58720,E,2.92,,241226,,,A*50\n"
  "$GNRMC,091550.00,A,3825.45380,N,02708.59860,E,2.81,,241226,,,A*55\n"
  "$GNRMC,091600.00,A,3825.45440,N,02708.59920,E,0.32,,241226,,,A*57\n";

void setup() {
  Serial.begin(115200);
#ifdef ESP32
  GPS.begin(9600, SERIAL_8N1, 16, 17);  // «RX, TX pinlerini kendin seçersin.¦You choose the RX and TX pins yourself.»
#else
  GPS.begin(9600);
#endif
  «kartVar¦haveCard» = SD.begin(SD_CS);
  Serial.println(«kartVar¦haveCard» ? "«iz karta da yazilacak¦the track goes to the card, too»" : "«SD kart yok, yalniz monitor¦no SD card, monitor only»");
  Serial.println("«tarih,saat,enlem,boylam,toplam_m¦date,time,latitude,longitude,total_m»");
}

void loop() {
  static unsigned long «sonHarf¦lastByte» = 0;
  while (GPS.available()) {
    «al¦receive»(GPS.read());
    «sonHarf¦lastByte» = millis();
  }
  if (Serial.read() == 'o')
    for (const char *p = «ORNEK¦SAMPLE»; pgm_read_byte(p); p++) «al¦receive»(pgm_read_byte(p));
  if (millis() - «sonHarf¦lastByte» > 5000) {
    «sonHarf¦lastByte» = millis();
    Serial.println("«GPS'ten veri yok: TX kablosuna bak (o: ornek yuruyus)¦no data from the GPS: check its TX wire (o: sample walk)»");
  }
}
