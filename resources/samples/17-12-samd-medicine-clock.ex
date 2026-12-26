name: «SAMD_Ilac_Saati¦SAMD_Medicine_Clock»
title: «SAMD21: Uyuyarak bekleyen ilaç saati (RTC alarmı)¦SAMD21: Medicine reminder that sleeps between alarms (RTC)»
cat: families
boards: samd21
lib: RTCZero
parts: «Pasif buzzer, 220 Ω direnç, düğme¦Passive buzzer, 220 Ω resistor, push button»
wiring: «Pin 4 → 220 Ω → buzzer → GND, pin 7 → düğme → GND¦Pin 4 → 220 Ω → buzzer → GND, pin 7 → button → GND»
about: «SAMD21'in içinde takvimli bir saat (RTC) vardır. Zero ve MKR kartlarında kristal onu doğru yürütür, ayrı bir saat modülü gerekmez; kristalsiz Nano 33 IoT'de ise saat günde bir saatten fazla şaşabilir. Kart iki alarm arasında derin uykuda (standby) bekler ve onu yalnız RTC uyandırır. Uykuda USB kapalıdır.¦The SAMD21 has a clock with a calendar inside (RTC). On the Zero and the MKR boards a crystal keeps it right, so no clock module is needed; the Nano 33 IoT has no crystal, and there the clock can be off by more than an hour a day. Between two alarms the board is in deep sleep (standby), and only the RTC wakes it. USB is off while it sleeps.»
try: «İlk 30 saniyede monitörden 07:59 gibi bir saat gönder: bir dakika sonra çalar, düğme susturur. Uyuyan karta yükleme yapmak için RESET düğmesine arka arkaya iki kez bas. Hayati bir ilaçta yalnız buna güvenme.¦Within the first 30 seconds send a time such as 07:59 from the monitor: it rings one minute later, and the button stops it. To upload to a sleeping board press RESET twice in a row. Do not rely on this alone for a vital medicine.»
---
#include <RTCZero.h>

const uint8_t «ILACLAR¦DOSES»[][2] = {{8, 0}, {14, 0}, {20, 0}};  // «Saat, dakika; erkenden geçe doğru¦Hour, minute; from early to late»
const int BUZZER = 4, «DUGME¦BUTTON» = 7;
RTCZero «saat¦clock»;
volatile bool «vakit¦due» = false;

void «alarm¦onAlarm»() {
  «vakit¦due» = true;
}

void «iki¦two»(int n) {
  if (n < 10) Serial.print('0');
  Serial.print(n);
}

// «Şimdiden sonraki ilk saati kur; bugün kalmadıysa yarının ilki.¦Set the first time after now; if none is left today, the first of tomorrow.»
void «sonrakiniKur¦setNext»() {
  int «simdi¦now» = «saat¦clock».getHours() * 60 + «saat¦clock».getMinutes();
  const uint8_t *«sec¦next» = «ILACLAR¦DOSES»[0];
  for (const auto &i : «ILACLAR¦DOSES») {
    if (i[0] * 60 + i[1] <= «simdi¦now») continue;
    «sec¦next» = i;
    break;
  }
  «saat¦clock».setAlarmTime(«sec¦next»[0], «sec¦next»[1], 0);
  «saat¦clock».enableAlarm(RTCZero::MATCH_HHMMSS);
  Serial.print("«simdi¦now» ");
  «iki¦two»(«saat¦clock».getHours());
  Serial.print(':');
  «iki¦two»(«saat¦clock».getMinutes());
  Serial.print(", «sonraki¦next» ");
  «iki¦two»(«sec¦next»[0]);
  Serial.print(':');
  «iki¦two»(«sec¦next»[1]);
  Serial.println();
}

void «cal¦ring»() {
  uint32_t t = millis();
  while (digitalRead(«DUGME¦BUTTON») == HIGH && millis() - t < 10UL * 60 * 1000) {  // «En çok on dakika¦Ten minutes at most»
    tone(BUZZER, 2000, 150);
    digitalWrite(LED_BUILTIN, HIGH);
    delay(300);
    digitalWrite(LED_BUILTIN, LOW);
    delay(700);
  }
}

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
  «saat¦clock».begin();  // «RESET saati bozmaz, elektrik kesilmesi bozar.¦A RESET keeps the time, a power cut does not.»
  «saat¦clock».attachInterrupt(«alarm¦onAlarm»);
  «sonrakiniKur¦setNext»();  // «Aşağıdaki 30 saniyeye denk gelen vakit de kaçmasın.¦So that a dose due during the 30 seconds below is not missed either.»

  digitalWrite(LED_BUILTIN, HIGH);
  while (millis() < 30000) {
    if (!Serial.available()) continue;
    int h = Serial.parseInt(), m = Serial.parseInt();
    while (Serial.available()) Serial.read();
    if (h < 0 || h > 23 || abs(m) > 59) continue;
    «saat¦clock».setTime(h, abs(m), 0);
    «sonrakiniKur¦setNext»();
  }
  digitalWrite(LED_BUILTIN, LOW);
  «sonrakiniKur¦setNext»();
  Serial.flush();
#ifdef USBCON
  USBDevice.detach();  // «Açık USB ile uykuya geçmek sorun çıkarır.¦Falling asleep with USB running causes trouble.»
#endif
}

void loop() {
  while (!«vakit¦due») {
    SysTick->CTRL &= ~SysTick_CTRL_TICKINT_Msk;  // «Her ms gelen kesme uykuyu bozmasın.¦Keep the interrupt that comes every ms from disturbing the sleep.»
    «saat¦clock».standbyMode();
    SysTick->CTRL |= SysTick_CTRL_TICKINT_Msk;
  }
  «vakit¦due» = false;
  «cal¦ring»();
  «sonrakiniKur¦setNext»();
}
