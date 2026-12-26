name: «Metin_Isleme¦Working_With_Text»
title: «Metinle çalışma¦Working with text»
cat: memory
about: «Aynı işi String ve sabit boylu char dizisiyle yapar. String kolaydır; uzun süre çalışan programda char dizisi belleği parçalamaz.¦Does the same with String and with a char array. String is easy; in programs that run for long, a char array does not break up the memory.»
try: «Monitörden “ad=Ayşe” ya da “yas=30” gibi bir satır gönder.¦Send a line such as “name=Ada” or “age=30” from the monitor.»
---
void setup() {
  Serial.begin(115200);

  String s = "  «Sicaklik¦Temperature»=24.5  ";
  s.trim();
  int «esit¦equals» = s.indexOf('=');
  Serial.println(s.substring(0, «esit¦equals»));        // «eşittir işaretinden önce¦before the equals sign»
  Serial.println(s.substring(«esit¦equals» + 1).toFloat() + 1);  // «sayıya çevrildi¦turned into a number»
  s.replace("24", "25");
  s.toUpperCase();
  Serial.println(s);

  char b[32];
  snprintf(b, sizeof(b), "%02d:%02d:%02d", 7, 5, 9);     // «Sığmayanı keser, taşmaz.¦Cuts what does not fit, never runs over.»
  Serial.println(b);
}

void loop() {
  static char «satir¦line»[32];
  static byte n = 0;
  if (!Serial.available()) return;
  char c = Serial.read();
  if (c != '\n') {
    if (c != '\r' && n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
    return;
  }
  «satir¦line»[n] = 0;
  n = 0;
  char *«deger¦value» = strchr(«satir¦line», '=');
  if (!«deger¦value») return;
  *«deger¦value»++ = 0;  // «Metni ikiye ayırır.¦Splits the text in two.»
  Serial.print(«satir¦line»);
  Serial.print(" -> ");
  Serial.println(«deger¦value»);
}
