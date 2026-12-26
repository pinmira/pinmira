name: «Komut_Tablosu¦Command_Table»
title: «Komut tablosu ve işlev işaretçileri¦Command table with function pointers»
cat: design
about: «Her komut tabloda bir satırdır: adı, kaç değer istediği, açıklaması ve çalıştıracağı işlev. Yardım metni ve “eksik değer” uyarısı da aynı tablodan üretilir, bu yüzden komutlar ile açıklamaları birbirinden kopmaz.¦Every command is one line of a table: its name, how many values it needs, a description and the function to run. The help text and the warning about missing values come from the same table, so commands and descriptions cannot drift apart.»
try: «Şunları gönder: yardim, led, led 1, oku 0, sure. Sonra bir işlev yazıp tabloya tek satır ekle.¦Send: help, led, led 1, read 0, uptime. Then write a function and add one line to the table.»
---
#ifndef LED_BUILTIN
#define LED_BUILTIN 2  // «Bazı ESP32 kartlarında tanımlı değildir.¦Some ESP32 boards do not define it.»
#endif

void «yardim¦help»(int *);

void led(int *«deger¦value») {
  digitalWrite(LED_BUILTIN, «deger¦value»[0] ? HIGH : LOW);
  Serial.println("«tamam¦ok»");
}

void «oku¦read»(int *«deger¦value») {
  if («deger¦value»[0] < 0 || «deger¦value»[0] >= (int)NUM_ANALOG_INPUTS) {
    Serial.println("«boyle bir giris yok¦no such input»");
    return;
  }
  Serial.println(analogRead(A0 + «deger¦value»[0]));
}

void «sure¦uptime»(int *) {
  Serial.print(millis() / 1000);
  Serial.println(" s");
}

struct «Komut¦Command» {
  const char *«ad¦name»;
  byte «adet¦needs»;  // «İstediği değer sayısı¦Number of values»
  const char *«aciklama¦text»;
  void (*«is¦run»)(int *«deger¦value»);
};

const «Komut¦Command» «KOMUTLAR¦COMMANDS»[] = {
  {"«yardim¦help»", 0, "«bu listeyi yazar¦prints this list»", «yardim¦help»},
  {"led", 1, "«0 sondurur, 1 yakar¦0 switches off, 1 on»", led},
  {"«oku¦read»", 1, "«analog girisi okur: 0, 1, 2...¦reads an analog input: 0, 1, 2...»", «oku¦read»},
  {"«sure¦uptime»", 0, "«kac saniyedir calistigi¦seconds since the start»", «sure¦uptime»},
};
const byte «EN_COK¦MAX_VALUES» = 3;

void «yardim¦help»(int *) {
  for (const «Komut¦Command» &k : «KOMUTLAR¦COMMANDS») {
    Serial.print("  ");
    Serial.print(k.«ad¦name»);
    for (byte i = 0; i < k.«adet¦needs»; i++) Serial.print(" <«sayi¦number»>");
    Serial.print(" - ");
    Serial.println(k.«aciklama¦text»);
  }
}

void «calistir¦execute»(char *«satir¦line») {
  char *«ad¦name» = strtok(«satir¦line», " ");
  if (!«ad¦name») return;
  for (const «Komut¦Command» &k : «KOMUTLAR¦COMMANDS») {
    if (strcmp(«ad¦name», k.«ad¦name») != 0) continue;
    int «deger¦value»[«EN_COK¦MAX_VALUES»] = {0};
    byte n = 0;
    while (n < «EN_COK¦MAX_VALUES») {
      char *«parca¦part» = strtok(nullptr, " "), *«son¦end»;
      if (!«parca¦part») break;
      «deger¦value»[n++] = strtol(«parca¦part», &«son¦end», 10);
      if (*«son¦end») {  // «strtol sayının bittiği yeri gösterir.¦strtol tells where the number ended.»
        Serial.print("«sayi degil¦not a number»: ");
        Serial.println(«parca¦part»);
        return;
      }
    }
    if (n < k.«adet¦needs») {
      Serial.print("«eksik deger, gereken¦too few values, needed»: ");
      Serial.println(k.«adet¦needs»);
      return;
    }
    k.«is¦run»(«deger¦value»);
    return;
  }
  Serial.print("«bilinmeyen komut¦unknown command»: ");
  Serial.println(«ad¦name»);
}

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  «yardim¦help»(nullptr);
}

void loop() {
  static char «satir¦line»[40];
  static byte n = 0;
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n') {
      «satir¦line»[n] = 0;
      n = 0;
      «calistir¦execute»(«satir¦line»);
    } else if (c != '\r' && n < sizeof(«satir¦line») - 1) {
      «satir¦line»[n++] = c;
    }
  }
}
