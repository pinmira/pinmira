name: «R4_Kendini_Ayarlayan_Saat¦R4_Clock_That_Learns»
title: «UNO R4: Kendi hatasını öğrenen çalar saat (RTC alarmı)¦UNO R4: Alarm clock that learns its own error (RTC alarm)»
cat: families
boards: renesas_uno
parts: «Pasif buzzer, 220 Ω direnç, düğme¦Passive buzzer, 220 Ω resistor, push button»
wiring: «Pin 8 → 220 Ω → buzzer → GND, pin 2 → düğme → GND¦Pin 8 → 220 Ω → buzzer → GND, pin 2 → button → GND»
about: «UNO R4'ün içinde alarmı olan bir saat (RTC) vardır, ama onu kristal değil çipteki kaba osilatör yürütür; veri sayfası 32,8 kHz yerine 27,9 ile 37,7 kHz arasına izin verir, bu da en kötü durumda günde üç saatten fazla hata demektir. Program saati iki kez doğru girdiğinde kaymayı hesaplar ve sonraki zamanı, alarmı da düzeltilmiş hızla bulur.¦The UNO R4 has a clock with an alarm inside (RTC), but it runs from a rough oscillator in the chip and not from a crystal; the data sheet allows 27.9 to 37.7 kHz instead of 32.8 kHz, which in the worst case means more than three hours of error per day. When you have entered the right time twice, the program works out the drift and corrects the time and the alarm from then on.»
try: «“saat 18:30:00” ve “alarm 07:00” gönder. Birkaç saat sonra saati yeniden gönder: program günde kaç saniye şaştığını yazar. İki giriş arası ne kadar uzunsa sonuç o kadar iyidir.¦Send “time 18:30:00” and “alarm 07:00”. Send the time again some hours later: the program tells how many seconds a day it was off. The longer the gap between the two, the better the result.»
---
#include "RTC.h"

const int BUZZER = 8, «DUGME¦BUTTON» = 2;
const long «GUN¦DAY» = 86400;
time_t «rtcBas¦rtcStart» = 0;  // «Son ayarda RTC ne gösteriyordu?¦What did the RTC show when it was last set?»
long «gercekBas¦realStart» = 0, «alarmSn¦alarmSec» = -1;  // «Günün saniyesi; -1: alarm yok¦Second of the day; -1: no alarm»
double «hiz¦rate» = 1;  // «RTC'nin bir saniyesi gerçekte kaç saniye?¦How many real seconds is one second of the RTC?»
bool «ayarli¦isSet» = false;
volatile bool «caliyor¦ringing» = false;

void «alarm¦onAlarm»() {
  «caliyor¦ringing» = true;
}

time_t «rtcOku¦readRtc»() {
  RTCTime t;
  RTC.getTime(t);
  return t.getUnixTime();
}

long «gunSaniyesi¦secondOfDay»() {
  return (long)(«gercekBas¦realStart» + («rtcOku¦readRtc»() - «rtcBas¦rtcStart») * «hiz¦rate») % «GUN¦DAY»;
}

void «yaz¦printTime»(long s) {
  char m[12];
  snprintf(m, sizeof(m), "%02ld:%02ld:%02ld", s / 3600 % 24, s / 60 % 60, s % 60);
  Serial.print(m);
}

void «alarmKur¦setAlarm»() {
  if («alarmSn¦alarmSec» < 0 || !«ayarli¦isSet») return;
  long «kalan¦left» = («alarmSn¦alarmSec» - «gunSaniyesi¦secondOfDay»() + «GUN¦DAY») % «GUN¦DAY»;
  if («kalan¦left» < 2) «kalan¦left» += «GUN¦DAY»;  // «Şu an çalan alarm yarına kalır.¦The alarm that is ringing now is next due tomorrow.»
  // «Gerçek süre, RTC'nin kendi saniyelerine çevrilir.¦The real time is turned into seconds of the RTC.»
  RTCTime «hedef¦target»(«rtcOku¦readRtc»() + (time_t)(«kalan¦left» / «hiz¦rate»));
  AlarmMatch m;
  m.addMatchSecond();
  m.addMatchMinute();
  m.addMatchHour();
  m.addMatchDay();
  bool «tamam¦ok» = RTC.setAlarmCallback(«alarm¦onAlarm», «hedef¦target», m);
  Serial.print(«tamam¦ok» ? "«alarma kalan¦time to the alarm» " : "«alarm kurulamadi¦could not set the alarm» ");
  «yaz¦printTime»(«kalan¦left»);
  Serial.println();
}

void «saatiGir¦enterTime»(long «gercek¦real») {
  time_t «simdi¦now» = «rtcOku¦readRtc»();
  double «gecen¦passed» = («simdi¦now» - «rtcBas¦rtcStart») * «hiz¦rate»;
  if («ayarli¦isSet» && «gecen¦passed» >= 600) {  // «On dakikadan kısa sürede bir saniyelik elle giriş hatası çok yer tutar.¦Within ten minutes an entry that is one second off counts too much.»
    long «hata¦error» = («gercek¦real» - «gunSaniyesi¦secondOfDay»() + «GUN¦DAY» * 3 / 2) % «GUN¦DAY» - «GUN¦DAY» / 2;  // «±12 saat¦±12 hours»
    Serial.print("«gunluk hata (s)¦error per day (s)»: ");
    Serial.println(-«hata¦error» / «gecen¦passed» * «GUN¦DAY», 0);
    «hiz¦rate» *= («gecen¦passed» + «hata¦error») / «gecen¦passed»;
  }
  «rtcBas¦rtcStart» = «simdi¦now»;
  «gercekBas¦realStart» = «gercek¦real»;
  «ayarli¦isSet» = true;
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  RTC.begin();
  RTCTime t(1, Month::JANUARY, 2026, 0, 0, 0, DayOfWeek::THURSDAY, SaveLight::SAVING_TIME_INACTIVE);
  RTC.setTime(t);  // «RTC bundan sonra yalnız sayar, hiç düzeltilmez.¦From now on the RTC only counts and is never corrected.»
}

void loop() {
  if (Serial.available()) {
    String s = Serial.readStringUntil('\n');
    int h = 0, m = 0, sn = 0;
    int n = sscanf(s.c_str() + s.indexOf(' ') + 1, "%d:%d:%d", &h, &m, &sn);
    if (n < 2 || h < 0 || h > 23 || m < 0 || m > 59 || sn < 0 || sn > 59) Serial.println("«ornek: saat 18:30:00 ya da alarm 07:00¦example: time 18:30:00 or alarm 07:00»");
    else if (s.startsWith("alarm")) «alarmSn¦alarmSec» = h * 3600L + m * 60;
    else «saatiGir¦enterTime»(h * 3600L + m * 60 + sn);
    «alarmKur¦setAlarm»();
  }

  if («caliyor¦ringing») {
    tone(BUZZER, 2000, 200);
    if (digitalRead(«DUGME¦BUTTON») == LOW) {
      «caliyor¦ringing» = false;
      «alarmKur¦setAlarm»();
    }
  }
  static unsigned long «an¦since» = 0;
  if (millis() - «an¦since» >= 10000 && «ayarli¦isSet») {
    «an¦since» = millis();
    «yaz¦printTime»(«gunSaniyesi¦secondOfDay»());
    Serial.println();
  }
  delay(400);
}
