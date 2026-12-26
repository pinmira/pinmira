name: «Hareket_Alarmi¦Motion_Alarm»
title: «Hareket alarmı ve giriş süresi¦Motion alarm with entry time»
cat: digital
boards: avr
parts: «HC-SR501 hareket algılayıcı (PIR), düğme, aktif buzzer¦HC-SR501 motion sensor (PIR), push button, active buzzer»
wiring: «PIR: VCC → 5V, GND → GND, OUT → pin 2. Pin 3 → düğme → GND. Pin 8 → buzzer → GND¦PIR: VCC → 5V, GND → GND, OUT → pin 2. Pin 3 → button → GND. Pin 8 → buzzer → GND»
about: «PIR, sıcak bir beden hareket edince çıkışını 1 yapar. Alarm hemen çalmaz: çıkarken evden ayrılmana, girince düğmeyle kapatmana yetecek süre tanır.¦A PIR sets its output to 1 when something warm moves. The alarm does not sound at once: it leaves time to go out, and time to switch it off when you come in.»
try: «Simülatörde beş saniye bekle, D2'yi 1 yap ve sürenin dolmasını izle; D3 kapatır. Gerçekte süreleri 30-60 saniye yap: PIR de açılışta yaklaşık bir dakikada durulur.¦In the simulator wait five seconds, set D2 to 1 and watch the time run out; D3 switches off. For real use set the times to 30-60 seconds: a PIR also needs about a minute to settle after power-up.»
---
const int PIR = 2, «DUGME¦BUTTON» = 3, BUZZER = 8;
const unsigned long «CIKIS_SURESI¦EXIT_TIME» = 5000, «GIRIS_SURESI¦ENTRY_TIME» = 4000;

enum «Durum¦State» { «KAPALI¦OFF», «CIKIS¦LEAVING», «NOBET¦WATCHING», «GIRIS¦ENTERING», ALARM };
const char *const «AD¦NAME»[] = {"«kapali¦off»", "«cikis suresi¦time to leave»", "«nobette¦watching»", "«hareket! kapatmak icin dugmeye bas¦motion! press the button to switch off»", "ALARM"};
«Durum¦State» «durum¦state»;
unsigned long «giris¦entered»;

void «gec¦enter»(«Durum¦State» «yeni¦next») {
  «durum¦state» = «yeni¦next»;
  «giris¦entered» = millis();
  Serial.println(«AD¦NAME»[«yeni¦next»]);
}

bool «basildi¦pressed»() {
  static bool «basili¦held» = false;
  static unsigned long «an¦since» = 0;
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON») == LOW;
  if («simdi¦now» == «basili¦held» || millis() - «an¦since» < 30) return false;
  «basili¦held» = «simdi¦now»;
  «an¦since» = millis();
  return «simdi¦now»;
}

void setup() {
  Serial.begin(115200);
  pinMode(PIR, INPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(BUZZER, OUTPUT);
  «gec¦enter»(«CIKIS¦LEAVING»);
}

void loop() {
  if («basildi¦pressed»()) «gec¦enter»(«durum¦state» == «KAPALI¦OFF» ? «CIKIS¦LEAVING» : «KAPALI¦OFF»);

  unsigned long t = millis() - «giris¦entered»;
  bool «ses¦sound» = false;
  switch («durum¦state») {
    case «KAPALI¦OFF»:
      break;
    case «CIKIS¦LEAVING»:  // «Bu sırada PIR'e hiç bakılmaz.¦The PIR is not looked at yet.»
      «ses¦sound» = t % 1000 < 40;
      if (t >= «CIKIS_SURESI¦EXIT_TIME») «gec¦enter»(«NOBET¦WATCHING»);
      break;
    case «NOBET¦WATCHING»:
      if (digitalRead(PIR) == HIGH) «gec¦enter»(«GIRIS¦ENTERING»);
      break;
    case «GIRIS¦ENTERING»:  // «Hareket dursa da süre işler.¦The time keeps running even if the motion stops.»
      «ses¦sound» = t % 300 < 60;
      if (t >= «GIRIS_SURESI¦ENTRY_TIME») «gec¦enter»(ALARM);
      break;
    case ALARM:
      «ses¦sound» = true;
      break;
  }
  digitalWrite(BUZZER, «ses¦sound»);
}
