name: «Kapi_Gunlugu¦Door_Log»
title: «Kapının günlüğü¦Log of a door»
cat: sensors
parts: «Mıknatıslı kapı ya da pencere anahtarı (reed)¦Magnetic door or window switch (reed)»
wiring: «Pin 2 → anahtar → GND (kapı kapalıyken anahtar kapalı)¦Pin 2 → switch → GND (closed while the door is shut)»
about: «Bilgisayar bağlı değilken olanları da hatırlar. Saniyede bir ölçüm yerine yalnız değişim anları saklanır: 40 olay 200 bayt tutar ve haftalarca yetebilir. Yer bitince en eski olay silinir.¦It also remembers what happened while no computer was connected. Instead of one reading a second, only the moments of change are kept: 40 events take 200 bytes and can last for weeks. When it is full, the oldest event goes.»
try: «Kapıyı birkaç kez aç kapa, sonra g gönder. Süreler ne kadar önce olduğunu söyler; kartın saati yoktur.¦Open and close the door a few times, then send l. The times tell how long ago it was; the board has no clock.»
---
const int «KAPI¦DOOR» = 2;

struct «Olay¦Event» {
  unsigned long «an¦when»;  // ms
  bool «acik¦open»;
};
const byte N = 40;
«Olay¦Event» «olay¦events»[N];
unsigned int «adet¦count» = 0;  // «Açılıştan beri bütün olaylar; silinenler de sayılır.¦All events since the start, the forgotten ones included»

// «k. olay hep k % N yerindedir; başka bir işaretçi gerekmez.¦Event number k always sits at k % N, so no other pointer is needed.»
«Olay¦Event» &«olayNo¦eventNo»(unsigned int k) {
  return «olay¦events»[k % N];
}

void «ekle¦add»(bool «acik¦open») {
  «olayNo¦eventNo»(«adet¦count») = {millis(), «acik¦open»};
  «adet¦count»++;
  Serial.println(«acik¦open» ? "«acildi¦opened»" : "«kapandi¦closed»");
}

void «sureYaz¦printTime»(unsigned long ms) {
  unsigned long s = ms / 1000;
  char «yazi¦text»[24];
  snprintf(«yazi¦text», sizeof(«yazi¦text»), "%5lu:%02u:%02u", s / 3600, (unsigned)(s / 60 % 60), (unsigned)(s % 60));
  Serial.print(«yazi¦text»);
}

void «listele¦list»() {
  unsigned long «simdi¦now» = millis();
  unsigned int «ilk¦first» = «adet¦count» > N ? «adet¦count» - N : 0;
  if («ilk¦first») {
    Serial.print(«ilk¦first»);
    Serial.println(" «eski olay silindi¦older events are gone»");
  }
  Serial.println("   «ne kadar once    durum      ne kadar surdu¦   how long ago    state     how long it lasted»");
  for (unsigned int k = «ilk¦first»; k < «adet¦count»; k++) {
    unsigned long «bitis¦end» = k + 1 < «adet¦count» ? «olayNo¦eventNo»(k + 1).«an¦when» : «simdi¦now»;
    «sureYaz¦printTime»(«simdi¦now» - «olayNo¦eventNo»(k).«an¦when»);
    Serial.print(«olayNo¦eventNo»(k).«acik¦open» ? "    «acik  ¦open  »" : "    «kapali¦closed»");
    «sureYaz¦printTime»(«bitis¦end» - «olayNo¦eventNo»(k).«an¦when»);
    Serial.println();
  }
}

void setup() {
  pinMode(«KAPI¦DOOR», INPUT_PULLUP);
  Serial.begin(115200);
  Serial.println("«Gunluk icin g gonder¦Send l for the log»");
  «ekle¦add»(digitalRead(«KAPI¦DOOR») == HIGH);
}

void loop() {
  bool «acik¦open» = digitalRead(«KAPI¦DOOR») == HIGH;
  const «Olay¦Event» &«son¦last» = «olayNo¦eventNo»(«adet¦count» - 1);
  if («acik¦open» != «son¦last».«acik¦open» && millis() - «son¦last».«an¦when» >= 50) «ekle¦add»(«acik¦open»);
  if (Serial.read() == '«g¦l»') «listele¦list»();
}
