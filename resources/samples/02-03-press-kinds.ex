name: «Kisa_Uzun_Cift¦Press_Kinds»
title: «Kısa, uzun ve çift basış¦Short, long and double press»
cat: digital
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Tek düğmeyle üç ayrı komut verir. Basılı kalma süresini ve iki basış arasını ölçer.¦Gives three commands with a single button by measuring how long it is held and the time between presses.»
try: «UZUN değerini 1500 yap ve uzun basışın ne zaman algılandığını izle.¦Set LONG to 1500 and watch when a long press is noticed.»
---
const int «DUGME¦BUTTON» = 2;
const unsigned long «TITRESIM¦BOUNCE» = 20, «UZUN¦LONG» = 600, «ARA¦GAP» = 300;

bool «basili¦pressed» = false, «uzunSoylendi¦longSaid» = false;
unsigned long «an¦since» = 0;
int «sayi¦count» = 0;

void setup() {
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
}

void loop() {
  bool «simdi¦now» = digitalRead(«DUGME¦BUTTON») == LOW;
  unsigned long «gecen¦passed» = millis() - «an¦since»;

  if («simdi¦now» != «basili¦pressed» && «gecen¦passed» > «TITRESIM¦BOUNCE») {
    «basili¦pressed» = «simdi¦now»;
    «an¦since» = millis();
    if («basili¦pressed») «uzunSoylendi¦longSaid» = false;
    else if (!«uzunSoylendi¦longSaid») «sayi¦count»++;
    return;
  }
  if («basili¦pressed» && !«uzunSoylendi¦longSaid» && «gecen¦passed» >= «UZUN¦LONG») {
    Serial.println("«uzun¦long»");
    «uzunSoylendi¦longSaid» = true;
    «sayi¦count» = 0;
  }
  // «İkinci basış gelir mi diye kısa bir süre beklenir.¦Wait a moment in case a second press follows.»
  if (!«basili¦pressed» && «sayi¦count» > 0 && «gecen¦passed» >= «ARA¦GAP») {
    Serial.println(«sayi¦count» == 1 ? "«kisa¦short»" : "«cift¦double»");
    «sayi¦count» = 0;
  }
}
