name: «Alarmla_Uyan¦Wake_By_Alarm»
title: «Uno: saat modülü uyandırsın, ölç, yeniden uyu (DS3231)¦Uno: woken by the clock module, measure, sleep again (DS3231)»
cat: design
boards: uno, mega
parts: «DS3231 saat modülü ve pili (pili şarj eden modüle CR2032 takma: ders 10-5); analog bir algılayıcı¦DS3231 clock module with its battery (no CR2032 in a module that charges it: lesson 10-5); an analog sensor»
wiring: «DS3231: VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (Uno'da A4, A5), SQW → pin 2. Algılayıcı: + → pin 5 (en çok 20 mA çekiyorsa), - → GND, çıkış → A0¦DS3231: VCC → 5V, GND → GND, SDA → SDA, SCL → SCL (A4, A5 on an Uno), SQW → pin 2. Sensor: + → pin 5 (if it takes 20 mA at most), - → GND, output → A0»
about: «Çipin kendi uyku saati kabadır, gerilim ve sıcaklıkla kayar ve kartı en geç 8 saniyede bir uyandırır. DS3231 ise günde yaklaşık 0,2 saniyeden az şaşar ve tam istediğin dakikada SQW ucunu LOW yapar; o ana kadar çip hiç uyanmaz. Algılayıcının beslemesi de pinden verilir: kimse bakmazken akım çekmez.¦The sleep timer inside the chip is coarse, drifts with voltage and temperature and wakes the board after 8 seconds at the latest. A DS3231 is off by less than about 0.2 seconds a day and pulls its SQW pin LOW at exactly the minute you want; until then the chip never wakes. The sensor gets its power from a pin as well, so it takes no current while nobody is looking.»
try: «ARALIK değerini 15 yap: kart günde yalnız 96 kez uyanır. Uyurken kartın akımını ölç; güç LED'i ve USB çipi yine çeker, çıplak bir ATmega328P'de mikroamperlere iner.¦Set INTERVAL to 15 and the board wakes only 96 times a day. Measure the current of the board while it sleeps; its power LED and USB chip still take theirs, a bare ATmega328P gets down to microamperes.»
---
#include <Wire.h>
#include <avr/sleep.h>

const int «UYANDIR¦WAKE_PIN» = 2, «ALGILAYICI_GUC¦SENSOR_POWER» = 5;
const byte «ARALIK¦INTERVAL» = 1;  // «dakika, 1 ile 59 arası¦minutes, from 1 to 59»
const byte DS3231 = 0x68, ALARM1 = 0x07, «DENETIM¦CONTROL» = 0x0E, «DURUM¦STATUS» = 0x0F;

byte «bcdYap¦toBcd»(byte v) { return v / 10 * 16 + v % 10; }
byte «bcdOku¦fromBcd»(byte v) { return v / 16 * 10 + v % 16; }

bool «yaz¦writeRegisters»(byte «no¦reg», const byte *«veri¦data», byte n) {
  Wire.beginTransmission(DS3231);
  Wire.write(«no¦reg»);
  Wire.write(«veri¦data», n);
  return Wire.endTransmission() == 0;
}

bool «oku¦readRegisters»(byte «no¦reg», byte *«veri¦data», byte n) {
  Wire.beginTransmission(DS3231);
  Wire.write(«no¦reg»);
  if (Wire.endTransmission(false) != 0 || Wire.requestFrom(DS3231, n) != n) return false;
  for (byte i = 0; i < n; i++) «veri¦data»[i] = Wire.read();
  return true;
}

// «Sıradaki alarmı kurar: saat ve dakika tutunca, saniye 0 iken. Saati de yazar.¦Sets the next alarm: when hour and minute match, at second 0. Prints the time as well.»
bool «alarmKur¦setAlarm»() {
  byte t[3], «durum¦status»;
  if (!«oku¦readRegisters»(0, t, 3)) return false;
  int «simdi¦now» = «bcdOku¦fromBcd»(t[2] & 0x3F) * 60 + «bcdOku¦fromBcd»(t[1] & 0x7F);
  char s[12];
  snprintf(s, sizeof(s), "%02d:%02d:%02d  ", «simdi¦now» / 60, «simdi¦now» % 60, «bcdOku¦fromBcd»(t[0] & 0x7F));
  Serial.print(s);

  // «Dakika bitmek üzereyse bir sonrakine kur: alarm, sen onu yazarken geçerse kart bir gün boyunca uyur.¦If the minute is nearly over, take the next one: should the moment pass while you are still writing the alarm, the board would sleep for a whole day.»
  int «hedef¦target» = («simdi¦now» + «ARALIK¦INTERVAL» + («bcdOku¦fromBcd»(t[0] & 0x7F) > 57 ? 1 : 0)) % 1440;
  // «Dördüncü baytın üst biti: güne bakma, her gün çal.¦Top bit of the fourth byte: ignore the date, ring every day.»
  const byte alarm[4] = {0, «bcdYap¦toBcd»(«hedef¦target» % 60), «bcdYap¦toBcd»(«hedef¦target» / 60), 0x80};
  const byte «ac¦enable» = 0b00000101;  // «SQW ucu alarm için, 1. alarm açık¦SQW pin used for alarms, alarm 1 on»
  if (!«yaz¦writeRegisters»(ALARM1, alarm, 4) || !«yaz¦writeRegisters»(«DENETIM¦CONTROL», &«ac¦enable», 1) || !«oku¦readRegisters»(«DURUM¦STATUS», &«durum¦status», 1)) return false;
  «durum¦status» &= ~1;  // «Çalan alarmın bayrağı silinmezse SQW LOW kalır ve kart hiç uyuyamaz.¦Unless the flag of the last alarm is cleared, SQW stays LOW and the board can never sleep.»
  return «yaz¦writeRegisters»(«DURUM¦STATUS», &«durum¦status», 1);
}

void «uyandi¦woken»() { detachInterrupt(digitalPinToInterrupt(«UYANDIR¦WAKE_PIN»)); }  // «LOW sürdükçe kesme durmadan gelirdi.¦Or the interrupt would come again and again while the pin is LOW.»

void «uyu¦sleepNow»() {
  Serial.flush();
  byte adc = ADCSRA;
  ADCSRA = 0;  // «Açık kalan ADC uykuda da akım çeker.¦An ADC that stays on takes current during sleep, too.»
  set_sleep_mode(SLEEP_MODE_PWR_DOWN);
  noInterrupts();
  sleep_enable();
  attachInterrupt(digitalPinToInterrupt(«UYANDIR¦WAKE_PIN»), «uyandi¦woken», LOW);  // «En derin uykudan Uno'yu bu pinde yalnız LOW düzeyi güvenle uyandırır.¦From the deepest sleep only a LOW level wakes an Uno reliably on this pin.»
  interrupts();
  sleep_cpu();
  sleep_disable();
  ADCSRA = adc;
}

int «olc¦measure»() {
  digitalWrite(«ALGILAYICI_GUC¦SENSOR_POWER», HIGH);
  delay(20);  // «Algılayıcı kendine gelsin.¦Give the sensor time to settle.»
  int v = analogRead(A0);
  digitalWrite(«ALGILAYICI_GUC¦SENSOR_POWER», LOW);
  return v;
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
  pinMode(«UYANDIR¦WAKE_PIN», INPUT_PULLUP);
  pinMode(«ALGILAYICI_GUC¦SENSOR_POWER», OUTPUT);
}

void loop() {
  if (!«alarmKur¦setAlarm»()) {
    Serial.println("«DS3231 cevap vermiyor: SDA, SCL ve beslemeye bak¦no answer from the DS3231: check SDA, SCL and power»");
    delay(1500);  // «Alarm kurulmadan uyumak, bir daha uyanmamak demektir.¦Sleeping without an alarm would mean never waking up again.»
    return;
  }
  Serial.println(«olc¦measure»());
  «uyu¦sleepNow»();
}
