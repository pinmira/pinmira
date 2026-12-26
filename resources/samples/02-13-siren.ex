name: «Ses_Efektleri¦Sound_Effects»
title: «Siren ve ses efektleri¦Siren and sound effects»
cat: digital
boards: avr
parts: «Pasif buzzer, 220 Ω direnç, düğme¦Passive buzzer, 220 Ω resistor, push button»
wiring: «Pin 8 → 220 Ω direnç → buzzer → GND. Pin 2 → düğme → GND¦Pin 8 → 220 Ω resistor → buzzer → GND. Pin 2 → button → GND»
about: «Her efekt, geçen süreyi frekansa çeviren tek bir formüldür. Bekleme olmadığı için düğme sesin ortasında bile hemen çalışır.¦Every effect is one formula that turns the time into a frequency. Nothing waits, so the button works at once, even in the middle of a sound.»
try: «Siren satırında 3000'i 600, 1500'ü 300 ve / 2'yi * 2 yap: aynı formül hızlı bir alarma dönüşür.¦In the siren line change 3000 to 600, 1500 to 300 and / 2 to * 2: the same formula becomes a fast alarm.»
---
const int BUZZER = 8, «DUGME¦BUTTON» = 2;
const char *const «AD¦NAME»[] = {"siren", "«iki ton¦two tones»", "«lazer¦laser»", "«para¦coin»", "«sessiz¦silence»"};
const int N = sizeof(«AD¦NAME») / sizeof(«AD¦NAME»[0]);

// «t: efekt başlayalı kaç ms oldu. Sonuç Hz, 0 ise sessiz.¦t: ms since the effect started. The result is in Hz, 0 means silence.»
int «frekans¦frequency»(int «efekt¦effect», unsigned long t) {
  switch («efekt¦effect») {
    case 0: return 1350 - abs((long)(t % 3000) - 1500) / 2;  // «600 → 1350 → 600, üç saniyede¦600 → 1350 → 600 in three seconds»
    case 1: return t % 1000 < 500 ? 960 : 770;
    case 2: t %= 500; return t < 250 ? 2500 - 8 * (int)t : 0;  // «2500'den 500'e hızla düşer.¦Falls quickly from 2500 to 500.»
    case 3: t %= 1500; return t < 80 ? 988 : t < 450 ? 1319 : 0;
    default: return 0;
  }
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
  pinMode(BUZZER, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.println(«AD¦NAME»[0]);
}

void loop() {
  static int «efekt¦effect» = 0, «calan¦playing» = 0;
  static unsigned long «basladi¦startedAt» = 0;
  if («basildi¦pressed»()) {
    «efekt¦effect» = («efekt¦effect» + 1) % N;
    «basladi¦startedAt» = millis();
    Serial.println(«AD¦NAME»[«efekt¦effect»]);
  }
  int hz = «frekans¦frequency»(«efekt¦effect», millis() - «basladi¦startedAt»);
  if (hz != «calan¦playing») {
    «calan¦playing» = hz;
    if (hz > 0) tone(BUZZER, hz);
    else noTone(BUZZER);
  }
  delay(5);
}
