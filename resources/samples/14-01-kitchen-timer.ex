name: «Mutfak_Saati¦Kitchen_Timer»
title: «Mutfak saati¦Kitchen timer»
cat: projects
boards: avr
lib: LiquidCrystal
parts: «16×2 LCD (HD44780), 2 adet 10 kΩ potansiyometre, 2 adet 220 Ω direnç, düğme, pasif buzzer¦16×2 LCD (HD44780), 2 potentiometers of 10 kΩ, 2 resistors of 220 Ω, button, passive buzzer»
wiring: «VSS, RW ve K → GND, VDD → 5V, 5V → 220 Ω → A, V0 → kontrast potansiyometresinin ortası. RS → pin 12, E → 11, D4-D7 → 7, 6, 5, 4. İkinci potansiyometrenin ortası → A0. İki potansiyometrenin uçları 5V ve GND. Pin 2 → düğme → GND, pin 8 → 220 Ω direnç → buzzer → GND¦VSS, RW and K → GND, VDD → 5V, 5V → 220 Ω → A, V0 → middle of the contrast potentiometer. RS → pin 12, E → 11, D4 to D7 → 7, 6, 5, 4. Middle of the second potentiometer → A0. Ends of both potentiometers to 5V and GND. Pin 2 → button → GND, pin 8 → 220 Ω resistor → buzzer → GND»
about: «Süreyi potansiyometreyle seç; düğmeye kısa basınca başlar ya da duraklar, uzun basınca sıfırlanır. Program saniye saymaz, bitiş anını not eder ve her seferinde kalanı hesaplar: ekranla uğraşırken geçen süre saati geri bırakmaz.¦Choose the time with the knob; press briefly to start or pause, hold to reset. The program does not count seconds. It notes the moment of the end and works out what is left each time, so the time spent on the display does not make it slow.»
try: «Kalan süre bir dakikanın altına inince kısa bir uyarı sesi ekle.¦Add a short warning sound when less than one minute is left.»
---
#include <LiquidCrystal.h>

LiquidCrystal lcd(12, 11, 7, 6, 5, 4);  // RS, E, D4, D5, D6, D7
const int «DUGME¦BUTTON» = 2, BUZZER = 8;

enum «Durum¦State» { «AYAR¦SETTING», «SAYIYOR¦RUNNING», «DURAKLADI¦PAUSED», «CALIYOR¦RINGING» };
const char *const «BASLIK¦HEADING»[] = {"«Sureyi sec     ¦Choose the time»", "«Calisiyor...   ¦Running...     »", "«Durakladi      ¦Paused         »", "«SURE DOLDU!    ¦TIME IS UP!    »"};
«Durum¦State» «durum¦state» = «AYAR¦SETTING»;
unsigned long «bitis¦endAt» = 0, «kalan¦left» = 0;  // ms

enum «Basis¦Press» { «YOK¦NONE», «KISA¦SHORT», «UZUN¦LONG» };

«Basis¦Press» «dugmeOku¦readButton»() {
  static bool «basili¦held» = false, «bildirildi¦reported» = false;
  static unsigned long «an¦since» = 0;
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («simdi¦now» != «basili¦held» && millis() - «an¦since» >= 30) {
    «basili¦held» = «simdi¦now»;
    «an¦since» = millis();
    if («basili¦held») «bildirildi¦reported» = false;
    else if (!«bildirildi¦reported») return «KISA¦SHORT»;  // «Kısa basış, bırakılınca belli olur.¦A short press is only known when the button is released.»
  }
  if («basili¦held» && !«bildirildi¦reported» && millis() - «an¦since» >= 800) {
    «bildirildi¦reported» = true;
    return «UZUN¦LONG»;
  }
  return «YOK¦NONE»;
}

void «goster¦show»() {
  static long «oncekiSaniye¦lastSecond» = -1;
  static int «oncekiDurum¦lastState» = -1;
  long s = («kalan¦left» + 999) / 1000;  // «Yukarı yuvarla: 0:00 ancak süre gerçekten bitince görünür.¦Round up: 0:00 shows only when the time is really over.»
  if (s == «oncekiSaniye¦lastSecond» && «durum¦state» == «oncekiDurum¦lastState») return;
  «oncekiSaniye¦lastSecond» = s;
  «oncekiDurum¦lastState» = «durum¦state»;
  char «yazi¦text»[12];
  snprintf(«yazi¦text», sizeof(«yazi¦text»), "%2d:%02d", (int)(s / 60), (int)(s % 60));
  lcd.setCursor(0, 0);
  lcd.print(«BASLIK¦HEADING»[«durum¦state»]);
  lcd.setCursor(0, 1);
  lcd.print(«yazi¦text»);
  Serial.print(«yazi¦text»);
  Serial.print("  ");
  Serial.println(«BASLIK¦HEADING»[«durum¦state»]);
}

void setup() {
  Serial.begin(115200);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(BUZZER, OUTPUT);
  lcd.begin(16, 2);
}

void loop() {
  «Basis¦Press» b = «dugmeOku¦readButton»();
  switch («durum¦state») {
    case «AYAR¦SETTING»:
      «kalan¦left» = map(analogRead(A0), 0, 1023, 1, 60) * 60000UL;
      if (b == «KISA¦SHORT») {
        «bitis¦endAt» = millis() + «kalan¦left»;
        «durum¦state» = «SAYIYOR¦RUNNING»;
      }
      break;
    case «SAYIYOR¦RUNNING»:
      // «Çıkarma, millis() 50 günde bir başa dönse de doğru kalır; işaretli türe çevirince geçmiş an eksi olur.¦The subtraction stays right even when millis() starts over after 50 days; as a signed number, a moment in the past is negative.»
      «kalan¦left» = max(0L, (long)(«bitis¦endAt» - millis()));
      if («kalan¦left» == 0) «durum¦state» = «CALIYOR¦RINGING»;
      else if (b == «KISA¦SHORT») «durum¦state» = «DURAKLADI¦PAUSED»;
      else if (b == «UZUN¦LONG») «durum¦state» = «AYAR¦SETTING»;
      break;
    case «DURAKLADI¦PAUSED»:
      if (b == «KISA¦SHORT») {
        «bitis¦endAt» = millis() + «kalan¦left»;  // «Durakladığı süre kadar ileri al.¦Moves the end by the length of the pause.»
        «durum¦state» = «SAYIYOR¦RUNNING»;
      } else if (b == «UZUN¦LONG») {
        «durum¦state» = «AYAR¦SETTING»;
      }
      break;
    case «CALIYOR¦RINGING»:
      static unsigned long «sonSes¦lastBeep» = 0;
      if (millis() - «sonSes¦lastBeep» >= 500) {
        «sonSes¦lastBeep» = millis();
        tone(BUZZER, 2000, 200);
      }
      if (b != «YOK¦NONE») «durum¦state» = «AYAR¦SETTING»;
      break;
  }
  «goster¦show»();
}
