name: «Ad_Esittir_Deger¦Name_Equals_Value»
title: «Ayarları metin olarak ver ve al¦Settings in and out as text»
cat: serial
about: «hiz=120 gibi satırlarla programı yeniden yüklemeden ayar değiştirirsin. “?” bütün ayarları aynı biçimde yazar: çıkan metni sakla, başka bir karta yapıştır, aynı ayarlar orada da olur.¦Lines such as speed=120 change a setting without a new upload. “?” prints all settings in the same form: keep the text, paste it into another board, and that one has the same settings.»
try: «? gönder. Sonra hiz=120, hiz=999 ve hzi=5 gönder: her birinin cevabı farklıdır.¦Send ?. Then send speed=120, speed=999 and sped=5: each gets a different answer.»
---
int «hiz¦speed» = 100, «isik¦light» = 50, «bekleme¦pause» = 500;

// «Yeni bir ayar için yalnız bu tabloya bir satır ekle.¦For a new setting, just add a line to this table.»
struct «Ayar¦Setting» {
  const char *«ad¦name»;
  int *«yer¦place»;  // «Değişkenin bellekteki adresi: tablo gerçek değişkeni değiştirir.¦Address of the variable in memory: the table changes the real one.»
  int «enAz¦low», «enCok¦high»;
};
const «Ayar¦Setting» «AYAR¦SETTINGS»[] = {
  {"«hiz¦speed»", &«hiz¦speed», 0, 255},
  {"«isik¦light»", &«isik¦light», 0, 100},
  {"«bekleme¦pause»", &«bekleme¦pause», 10, 5000},
};

void «yaz¦print»(const «Ayar¦Setting» &a) {
  Serial.print(a.«ad¦name»);
  Serial.print('=');
  Serial.println(*a.«yer¦place»);
}

void «isle¦handle»(char *«satir¦line») {
  if (!strcmp(«satir¦line», "?")) {
    for (const «Ayar¦Setting» &a : «AYAR¦SETTINGS») «yaz¦print»(a);
    return;
  }
  char *«esit¦equals» = strchr(«satir¦line», '=');
  if (!«esit¦equals») {
    Serial.println("«ad=deger ya da ? gonder¦send name=value or ?»");
    return;
  }
  *«esit¦equals» = 0;  // «Satırı ikiye böl: solda ad, sağda değer.¦Cut the line in two: the name on the left, the value on the right.»
  for (const «Ayar¦Setting» &a : «AYAR¦SETTINGS») {
    if (strcmp(«satir¦line», a.«ad¦name»)) continue;
    char *«son¦end»;
    long x = strtol(«esit¦equals» + 1, &«son¦end», 10);
    if («son¦end» == «esit¦equals» + 1 || *«son¦end» || x < a.«enAz¦low» || x > a.«enCok¦high») {
      Serial.print("«izin verilen¦allowed»: ");
      Serial.print(a.«enAz¦low»);
      Serial.print(" ... ");
      Serial.println(a.«enCok¦high»);
      return;
    }
    *a.«yer¦place» = x;
    «yaz¦print»(a);
    return;
  }
  Serial.print("«boyle bir ayar yok¦no such setting»: ");
  Serial.println(«satir¦line»);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  char «hepsi¦all»[] = "?";
  «isle¦handle»(«hepsi¦all»);
}

void loop() {
  static char «satir¦line»[32];
  static byte n = 0;
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\r') continue;
    if (c != '\n') {
      if (n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
      continue;
    }
    «satir¦line»[n] = 0;
    if (n) «isle¦handle»(«satir¦line»);
    n = 0;
  }
  digitalWrite(LED_BUILTIN, millis() / «bekleme¦pause» % 2);  // «Ayarların etkisi hemen görünür.¦The effect of a setting shows at once.»
}
