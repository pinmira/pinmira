name: «Sifreli_Alarm¦Alarm_With_Code»
title: «Şifreli kapı alarmı¦Door alarm with a code»
cat: projects
parts: «Mıknatıslı kapı anahtarı (reed), pasif buzzer, LED, 2 adet 220 Ω direnç¦Magnetic door switch (reed), passive buzzer, LED, 2 resistors of 220 Ω»
wiring: «Pin 2 → kapı anahtarı → GND (kapı kapalıyken anahtar kapalı). Pin 8 → 220 Ω direnç → buzzer → GND. Pin 13 → direnç → LED → GND, ya da kart üstündeki ışık¦Pin 2 → door switch → GND (closed while the door is shut). Pin 8 → 220 Ω resistor → buzzer → GND. Pin 13 → resistor → LED → GND, or the light on the board»
about: «Aynı şifre alarmı kurar ve susturur. Kapı açıkken kurulmaz; üç yanlış şifreden sonra tuşlar bir süre kilitlenir, böylece 10 000 şifreyi sırayla denemek bir günden uzun sürer. Siren kendiliğinden susar ama alarm kurulu kalır.¦The same code arms and silences the alarm. It cannot be armed while the door is open, and after three wrong codes the input is locked for a while, so trying all 10,000 codes takes more than a day. The siren stops by itself, but the alarm stays armed.»
try: «Monitörden 1230 gönder ve kapıyı aç. Sonra üç kez yanlış şifre yaz. Tuş takımı bağlamak istersen yalnız tusOku() değişir: yeni basılan tuşu döndürsün, # tuşu Enter yerine geçer.¦Send 1230 from the monitor and open the door. Then enter a wrong code three times. To connect a keypad, only readKey() has to change: let it return each newly pressed key; the # key takes the place of Enter.»
---
const char «SIFRE¦CODE»[] = "1230";
const int «KAPI¦DOOR» = 2, BUZZER = 8;
const unsigned long «SIREN¦SIREN_TIME» = 10000, «KILIT¦LOCK_TIME» = 30000;  // «ms; gerçek kullanımda siren 3 dakika¦ms; 3 minutes of siren in real use»

enum «Durum¦State» { «KAPALI¦OFF», «KURULU¦ARMED», ALARM };
«Durum¦State» «durum¦state» = «KAPALI¦OFF»;
unsigned long «giris¦entered» = 0, «kilitAni¦lockedAt» = 0;
int «yanlis¦wrong» = 0;

bool «kapiAcik¦doorOpen»() {
  return digitalRead(«KAPI¦DOOR») == HIGH;  // «Kablosu kesilirse de “açık” sayılır.¦A cut wire also counts as “open”.»
}

void «gec¦enter»(«Durum¦State» «yeni¦next», const char *«yazi¦text») {
  «durum¦state» = «yeni¦next»;
  «giris¦entered» = millis();
  Serial.println(«yazi¦text»);
}

// «Basılan rakam, satır sonu için '#', bir şey yoksa 0¦The digit pressed, '#' for the end of the line, 0 for nothing»
char «tusOku¦readKey»() {
  char c = Serial.read();
  return isDigit(c) ? c : c == '\n' ? '#' : 0;
}

void «sifreGeldi¦codeEntered»(bool «dogru¦correct») {
  if (!«dogru¦correct») {
    if (++«yanlis¦wrong» >= 3) {
      «kilitAni¦lockedAt» = millis();
      Serial.println("«Uc yanlis sifre: tuslar kilitlendi¦Three wrong codes: input is locked»");
    } else {
      Serial.println("«Yanlis sifre¦Wrong code»");
    }
    return;
  }
  «yanlis¦wrong» = 0;
  if («durum¦state» != «KAPALI¦OFF») «gec¦enter»(«KAPALI¦OFF», "«Alarm kapatildi¦Alarm switched off»");
  else if («kapiAcik¦doorOpen»()) Serial.println("«Kapi acik, once kapat¦The door is open, close it first»");
  else «gec¦enter»(«KURULU¦ARMED», "«Alarm kuruldu¦Alarm armed»");
}

void «tuslariIsle¦handleKeys»() {
  static char «girilen¦input»[sizeof(«SIFRE¦CODE»)];
  static byte n = 0;
  char k = «tusOku¦readKey»();
  if («yanlis¦wrong» >= 3) {
    if (millis() - «kilitAni¦lockedAt» < «KILIT¦LOCK_TIME») return;  // «Kilitliyken basılan tuşlar atılır.¦Keys pressed while locked are thrown away.»
    «yanlis¦wrong» = 0;
    n = 0;
    Serial.println("«Kilit acildi¦Unlocked»");
  }
  if (k == '#') {
    if (n == 0) return;
    «girilen¦input»[min(n, (byte)(sizeof(«girilen¦input») - 1))] = 0;
    «sifreGeldi¦codeEntered»(n == sizeof(«SIFRE¦CODE») - 1 && !strcmp(«girilen¦input», «SIFRE¦CODE»));
    n = 0;
  } else if (k) {
    if (n < sizeof(«girilen¦input») - 1) «girilen¦input»[n] = k;
    if (n < 255) n++;  // «Fazla rakam da sayılır: 12305 doğru şifre değildir.¦Extra digits count, too: 12305 is not the right code.»
  }
}

void setup() {
  pinMode(«KAPI¦DOOR», INPUT_PULLUP);
  pinMode(BUZZER, OUTPUT);
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
  Serial.println("«Hazir. Sifreyi yaz ve Enter'a bas¦Ready. Write the code and press Enter»");
}

void loop() {
  «tuslariIsle¦handleKeys»();
  if («durum¦state» == «KURULU¦ARMED» && «kapiAcik¦doorOpen»()) «gec¦enter»(ALARM, "«ALARM: kapi acildi!¦ALARM: the door was opened!»");

  unsigned long t = millis() - «giris¦entered»;
  if («durum¦state» == ALARM && t >= «SIREN¦SIREN_TIME» && !«kapiAcik¦doorOpen»()) «gec¦enter»(«KURULU¦ARMED», "«Kapi kapandi, alarm hala kurulu¦Door closed, alarm still armed»");

  // «Siren iki ses arasında gider gelir. tone() yalnız ses değişince çağrılır.¦The siren goes back and forth between two notes. tone() is only called when the note changes.»
  static int «calan¦playing» = 0;
  int hz = «durum¦state» != ALARM || t >= «SIREN¦SIREN_TIME» ? 0 : t / 400 % 2 ? 1200 : 900;
  if (hz != «calan¦playing») {
    «calan¦playing» = hz;
    if (hz) tone(BUZZER, hz);
    else noTone(BUZZER);
  }

  // «Kapalı: sönük, kurulu: saniyede bir kısa ışık, alarm: hızlı¦Off: dark, armed: a short flash every second, alarm: fast»
  digitalWrite(LED_BUILTIN, «durum¦state» == ALARM ? millis() % 200 < 100 : «durum¦state» == «KURULU¦ARMED» && millis() % 1000 < 50);
}
