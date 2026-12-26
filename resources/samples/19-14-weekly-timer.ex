name: «Haftalik_Zaman_Programi¦Weekly_Timer»
title: «Saatli priz: haftalık program¦Timer switch with a weekly programme»
cat: projects
parts: «DS3231 saat modülü ve pili (pili şarj eden modüle CR2032 takma: ders 10-5), 5 V röle modülü¦DS3231 clock module with its battery (no CR2032 in a module that charges it: lesson 10-5), 5 V relay module»
wiring: «DS3231: SDA → SDA, SCL → SCL (Uno'da A4, A5), VCC → 5V, GND → GND. Röle: IN → pin 4, VCC → 5V, GND → GND. Röleyle pil ya da adaptörle çalışan bir yük aç kapa; şebekeyi bir elektrikçiye bırak.¦DS3231: SDA → SDA, SCL → SCL (A4, A5 on an Uno), VCC → 5V, GND → GND. Relay: IN → pin 4, VCC → 5V, GND → GND. Switch a load that runs on a battery or an adapter; leave mains wiring to an electrician.»
about: «“Saat 07:00 olunca aç” diyen bir program, elektrik 07:01'de gelirse bütün gün kapalı kalır. Burada kart her an “şimdi açık mı olmalı?” diye tabloya sorar; sonuç yalnız saate bağlıdır ve kesintiden sonra kendiliğinden düzelir. Gece yarısını aşan aralık iki parçaya bakılarak çözülür. Saat modülü yoksa bir hafta 17 dakikada geçer.¦A program that says “switch on at 07:00” stays off all day if the power returns at 07:01. Here the board asks the table all the time “should it be on now?”; the answer depends on the time alone and is right again after any power cut. A period that crosses midnight is solved by looking at two pieces. Without a clock module a whole week passes in 17 minutes.»
try: «Kendi programını yaz. Sonra modelde Cumartesi 00:30'a bak: Cuma akşamı başlayan satır hâlâ açık tutuyor mu? DS3231'in saatini “I2C yazmaçları” örneğiyle kurabilirsin.¦Write your own programme. Then look at Saturday 00:30 in the model: does the line that started on Friday evening still keep it on? You can set the DS3231 with the example “I2C registers”.»
---
#include <Wire.h>

const int «ROLE¦RELAY» = 4;
const int «ROLE_ACIK¦RELAY_ON» = LOW, «ROLE_KAPALI¦RELAY_OFF» = HIGH;  // «Çoğu röle modülü LOW ile çeker.¦Most relay modules switch on with LOW.»

// «Her gün bir bit: Pazartesi 1, Salı 2 ... Pazar 64¦One bit per day: Monday 1, Tuesday 2 ... Sunday 64»
const byte «HAFTA_ICI¦WEEKDAYS» = 0b0011111, «HAFTA_SONU¦WEEKEND» = 0b1100000, «CUMA¦FRIDAY» = 0b0010000;
const char «GUN¦DAY»[][4] = {"«Pzt¦Mon»", "«Sal¦Tue»", "«Car¦Wed»", "«Per¦Thu»", "«Cum¦Fri»", "«Cmt¦Sat»", "«Paz¦Sun»"};

struct «Satir¦Line» {
  byte «gunler¦days»;
  int «bas¦start», «son¦end»;  // «gün başından beri dakika¦minutes since midnight»
};
constexpr int «saat¦at»(int h, int m) { return h * 60 + m; }
const «Satir¦Line» «PROGRAM¦PROGRAMME»[] = {
  {«HAFTA_ICI¦WEEKDAYS», «saat¦at»(7, 0), «saat¦at»(8, 15)},
  {«HAFTA_ICI¦WEEKDAYS», «saat¦at»(18, 30), «saat¦at»(23, 0)},
  {«HAFTA_SONU¦WEEKEND», «saat¦at»(9, 0), «saat¦at»(23, 30)},
  {«CUMA¦FRIDAY», «saat¦at»(22, 0), «saat¦at»(1, 30)},  // «Cumartesi 01:30'a kadar¦until 01:30 on Saturday»
};

bool «acikMi¦shouldBeOn»(byte «gun¦day», int «dakika¦minute») {  // «gun: 0 = Pazartesi¦day: 0 = Monday»
  byte «bugun¦today» = 1 << «gun¦day», «dun¦yesterday» = 1 << («gun¦day» + 6) % 7;
  for (const «Satir¦Line» &s : «PROGRAM¦PROGRAMME») {
    if (s.«bas¦start» < s.«son¦end») {
      if (s.«gunler¦days» & «bugun¦today» && «dakika¦minute» >= s.«bas¦start» && «dakika¦minute» < s.«son¦end») return true;
    } else {  // «Gece yarısını aşan satır: ya bu akşam başladı ya dün akşam.¦A line across midnight: it started either this evening or last evening.»
      if (s.«gunler¦days» & «bugun¦today» && «dakika¦minute» >= s.«bas¦start») return true;
      if (s.«gunler¦days» & «dun¦yesterday» && «dakika¦minute» < s.«son¦end») return true;
    }
  }
  return false;
}

// «Tarihten gün: her artık yılda bir gün fazladan kayar; yıl Mart'ta başlatılınca Şubat 29 sona kalır.¦Weekday from the date: every leap year shifts it by one more day; starting the year in March puts 29 February at the end.»
byte «haftaninGunu¦weekday»(int y, int a, int g) {
  if (a < 3) {
    a += 12;
    y--;
  }
  return (g + (13 * (a + 1)) / 5 + y + y / 4 - y / 100 + y / 400 + 5) % 7;  // «0 = Pazartesi¦0 = Monday»
}

byte «bcdOku¦fromBcd»(byte v) { return v / 16 * 10 + v % 16; }

// «1: saat okundu, 0: modül yok, -1: modül var ama saati kurulmamış¦1: time read, 0: no module, -1: there is a module but its clock is not set»
int «saatOku¦readClock»(byte &«gun¦day», int &«dakika¦minute») {
  Wire.beginTransmission(0x68);
  Wire.write(0);
  if (Wire.endTransmission(false) != 0 || Wire.requestFrom(0x68, 16) != 16) return 0;
  byte d[16];
  for (byte &x : d) x = Wire.read();
  «dakika¦minute» = «bcdOku¦fromBcd»(d[2] & 0x3F) * 60 + «bcdOku¦fromBcd»(d[1] & 0x7F);
  «gun¦day» = «haftaninGunu¦weekday»(2000 + «bcdOku¦fromBcd»(d[6]), «bcdOku¦fromBcd»(d[5] & 0x1F), «bcdOku¦fromBcd»(d[4] & 0x3F));
  return d[15] & 0x80 ? -1 : 1;  // «Bit 7: “saat bir ara durdu”¦Bit 7: “the clock stood still”»
}

void setup() {
  digitalWrite(«ROLE¦RELAY», «ROLE_KAPALI¦RELAY_OFF»);
  pinMode(«ROLE¦RELAY», OUTPUT);
  digitalWrite(«ROLE¦RELAY», «ROLE_KAPALI¦RELAY_OFF»);  // «ESP32, pinMode() öncesinde yazılan değeri yok sayar.¦An ESP32 ignores a value written before pinMode().»
  Serial.begin(115200);
  Wire.begin();
}

void loop() {
  static int «sonDakika¦lastMinute» = -1;
  static int «sonHal¦lastState» = -1;
  byte «gun¦day» = 0;
  int «dakika¦minute» = 0, «sonuc¦result» = «saatOku¦readClock»(«gun¦day», «dakika¦minute»);
  static const bool model = «sonuc¦result» == 0;  // «Yalnız açılışta karar verilir: sonradan gevşeyen bir kablo yüzünden röle uydurma saatle çalışmasın.¦Decided at the start only: if a wire comes loose later, the relay must not follow a made-up clock.»
  if (model) {  // «Model: Pazartesi 06:40'ta başlar, her 0,1 saniye bir dakikadır.¦Model: starts on Monday at 06:40, and every 0.1 second is one minute.»
    long t = millis() / 100 + «saat¦at»(6, 40);
    «gun¦day» = t / 1440 % 7;
    «dakika¦minute» = t % 1440;
  }

  bool «guvenilir¦trusted» = model || «sonuc¦result» == 1;
  bool «acik¦on» = «guvenilir¦trusted» && «acikMi¦shouldBeOn»(«gun¦day», «dakika¦minute»);  // «Yanlış saate göre açmaktansa kapalı kal.¦Better off than switched by a wrong clock.»
  digitalWrite(«ROLE¦RELAY», «acik¦on» ? «ROLE_ACIK¦RELAY_ON» : «ROLE_KAPALI¦RELAY_OFF»);

  if («acik¦on» != «sonHal¦lastState» || «dakika¦minute» / 60 != «sonDakika¦lastMinute» / 60) {
    char s[24];
    snprintf(s, sizeof(s), "%s %02d:%02d  ", «GUN¦DAY»[«gun¦day»], «dakika¦minute» / 60, «dakika¦minute» % 60);
    Serial.print(s);
    Serial.println(!«guvenilir¦trusted» ? "«saat kurulmamis ya da modul cevap vermiyor¦clock not set, or no answer from the module»" : «acik¦on» ? "«ACIK¦ON»" : "«kapali¦off»");
  }
  «sonHal¦lastState» = «acik¦on»;
  «sonDakika¦lastMinute» = «dakika¦minute»;
  delay(50);
}
