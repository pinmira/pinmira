name: «Gecis_Sayaci¦Passage_Counter»
title: «Saat saat geçiş sayacı¦Passage counter, hour by hour»
cat: projects
parts: «Engel görünce 0 veren kızılötesi engel algılayıcısı ya da ışık bariyeri¦Infrared obstacle sensor or light barrier that gives 0 when something is there»
wiring: «Algılayıcının OUT ucu → pin 2, GND → GND, + ucu → modülün istediği gerilim. Uçların adı modülün üstünde yazar.¦OUT of the sensor → pin 2, GND → GND, + → the voltage your module needs. The names of the pins are printed on the module.»
about: «Kapıdan ya da yoldan geçenleri sayar ve son 24 saati bir tablo olarak gösterir. Kısa bir parlama geçiş değildir; algılayıcının önünde duran biri de defalarca sayılmaz, uyarı olarak yazılır.¦Counts people or vehicles passing by and shows the last 24 hours as a table. A short glitch is not a passage, and somebody standing in front of the sensor is not counted again and again but reported.»
try: «Elini birkaç kez geçir ve t gönder. Saati ayarlamak için 08:30 yaz. Gerçek kullanım için SAAT değerini 3600000 yap.¦Pass your hand a few times and send t. To set the clock, send 08:30. For real use set HOUR to 3600000.»
---
const int «ALGILAYICI¦SENSOR» = 2;
const unsigned long «SAAT¦HOUR» = 5000;  // «ms. Denemek için bir saat 5 saniye sürer.¦ms. For a test, an hour takes 5 seconds.»
const unsigned long «EN_KISA¦SHORTEST» = 30, «TAKILDI¦STUCK» = 5000;

unsigned int «sayi¦count»[24];
int «saat¦hour» = 0;
unsigned long «saatBasi¦hourBegan» = 0;

void «tabloYaz¦printTable»() {
  unsigned int «enCok¦most» = 1;
  unsigned long «toplam¦total» = 0;
  for (unsigned int n : «sayi¦count») {
    «enCok¦most» = max(«enCok¦most», n);
    «toplam¦total» += n;
  }
  for (int k = 1; k <= 24; k++) {  // «En eski saat üstte, şimdiki saat altta¦Oldest hour on top, the present one at the bottom»
    int h = («saat¦hour» + k) % 24;
    char s[16];
    snprintf(s, sizeof(s), "%02d:00 %5u ", h, «sayi¦count»[h]);
    Serial.print(s);
    for (unsigned int i = 0; i < «sayi¦count»[h] * 30UL / «enCok¦most»; i++) Serial.print('#');
    Serial.println();
  }
  Serial.print("«toplam¦total» ");
  Serial.println(«toplam¦total»);
}

void «saatIlerle¦updateHour»() {
  while (millis() - «saatBasi¦hourBegan» >= «SAAT¦HOUR») {
    «saatBasi¦hourBegan» += «SAAT¦HOUR»;
    «saat¦hour» = («saat¦hour» + 1) % 24;
    «sayi¦count»[«saat¦hour»] = 0;  // «Dünkü sayının yerine¦Takes the place of yesterday's number»
  }
}

void «say¦count_»() {
  static bool «engel¦blocked» = false, «bildirildi¦reported» = false;
  static unsigned long «degisim¦changedAt» = 0;
  bool «simdi¦now» = digitalRead(«ALGILAYICI¦SENSOR») == LOW;
  unsigned long «sure¦time» = millis() - «degisim¦changedAt»;

  if («simdi¦now» != «engel¦blocked») {
    if («engel¦blocked» && «sure¦time» >= «EN_KISA¦SHORTEST») {  // «Geçiş bitince say: ne kadar sürdüğü ancak o zaman bellidir.¦Count at the end of the passage: only then is its length known.»
      «sayi¦count»[«saat¦hour»]++;
      Serial.println(«sayi¦count»[«saat¦hour»]);
    }
    «engel¦blocked» = «simdi¦now»;
    «bildirildi¦reported» = false;
    «degisim¦changedAt» = millis();
  } else if («engel¦blocked» && !«bildirildi¦reported» && «sure¦time» > «TAKILDI¦STUCK») {
    «bildirildi¦reported» = true;
    Serial.println("«UYARI: algilayicinin onunde bir sey duruyor¦WARNING: something is standing in front of the sensor»");
  }
}

void «komutOku¦readCommand»() {
  if (!Serial.available()) return;
  char s[8];
  s[Serial.readBytesUntil('\n', s, sizeof(s) - 1)] = 0;
  if (s[0] == 't') «tabloYaz¦printTable»();
  if (!isDigit(s[0]) || strlen(s) < 5 || s[2] != ':') return;
  «saat¦hour» = constrain(atoi(s), 0, 23);
  «saatBasi¦hourBegan» = millis() - constrain(atoi(s + 3), 0, 59) * («SAAT¦HOUR» / 60);
  memset(«sayi¦count», 0, sizeof(«sayi¦count»));
  Serial.println("«saat ayarlandi, sayaclar sifirlandi¦clock set, counters cleared»");
}

void setup() {
  pinMode(«ALGILAYICI¦SENSOR», INPUT_PULLUP);
  Serial.begin(115200);
  Serial.setTimeout(20);
  Serial.println("«Tablo icin t gonder¦Send t for the table»");
}

void loop() {
  «saatIlerle¦updateHour»();
  «say¦count_»();
  «komutOku¦readCommand»();
}
