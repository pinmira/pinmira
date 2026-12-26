name: «Gorev_Listesi¦Task_List»
title: «Aynı anda birçok iş¦Many jobs at once»
cat: design
about: «Her işin bir aralığı vardır; loop() zamanı geleni çalıştırır. İşletim sistemi olmadan aynı anda birçok iş böyle yürür.¦Every job has an interval and loop() runs the ones that are due. This is how many jobs run side by side without an operating system.»
try: «Listeye kendi görevini ekle. Bir görevin içine delay(400) koyunca diğerlerinin nasıl geciktiğini gör.¦Add a job of your own. Put delay(400) into one of them and see how the others are held up.»
---
struct «Gorev¦Task» {
  void (*«is¦job»)();
  unsigned long «aralik¦interval»;
  unsigned long «son¦last»;
};

void led() {
  digitalWrite(LED_BUILTIN, !digitalRead(LED_BUILTIN));
}
void «olc¦measure»() {
  Serial.print("A0 ");
  Serial.println(analogRead(A0));
}
void «saat¦showClock»() {
  Serial.print("«sure¦uptime» ");
  Serial.println(millis() / 1000);
}

«Gorev¦Task» «gorevler¦tasks»[] = {{led, 250, 0}, {«olc¦measure», 700, 0}, {«saat¦showClock», 1000, 0}};

void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
}

void loop() {
  unsigned long t = millis();
  for («Gorev¦Task» &g : «gorevler¦tasks») {
    if (t - g.«son¦last» < g.«aralik¦interval») continue;
    g.«son¦last» += g.«aralik¦interval»;
    g.«is¦job»();
  }
}
