name: «Sera¦Greenhouse»
title: «Sera denetimi (modelle)¦Greenhouse control (with a model)»
cat: projects
about: «Isıtıcı, pencere, lamba ve pompayı yönetme işi üçe ayrılmıştır: ölç, karar ver, uygula. Bütün kurallar kararVer() içinde yan yanadır; “ısıtıcı ile pencere aynı anda açık olamaz” gibi bir yasak da orada tek satırdır. Bir gün 48 saniyede geçer.¦Running heater, window, lamp and pump is split into three jobs: measure, decide, act. All rules stand side by side in decide(), and a ban such as “never heat with the window open” is one line there. A day passes in 48 seconds.»
try: «Pompanın sınırlarını 30 ve 45 yerine 50 ve 55 yap ve bir günde kaç kez suladığını say. Gerçek serada yalnız olc() ve uygula() değişir.¦Set the limits of the pump to 50 and 55 instead of 30 and 45 and count how often it waters in a day. For a real greenhouse only measure() and act() change.»
---
struct «Olcum¦Reading» {
  float «sicaklik¦temperature», «toprak¦soil», «isik¦light»;  // °C, %, %
  int «saat¦hour»;
};
struct «Cikis¦Outputs» {
  bool «isitici¦heater», «pencere¦window», «lamba¦lamp», «pompa¦pump»;
};

// «Bütün kurallar burada. Aradaki değerlerde eski durum korunur; bu yüzden önceki çıkışlar da gerekir.¦All rules are here. For values in between the old state stays, so the last outputs are needed, too.»
«Cikis¦Outputs» «kararVer¦decide»(const «Olcum¦Reading» &o, «Cikis¦Outputs» c) {
  if (o.«sicaklik¦temperature» < 16) c.«isitici¦heater» = true;
  if (o.«sicaklik¦temperature» > 19) c.«isitici¦heater» = false;
  if (o.«sicaklik¦temperature» > 28) c.«pencere¦window» = true;
  if (o.«sicaklik¦temperature» < 25) c.«pencere¦window» = false;
  if (o.«toprak¦soil» < 30) c.«pompa¦pump» = true;
  if (o.«toprak¦soil» > 45) c.«pompa¦pump» = false;
  c.«lamba¦lamp» = o.«isik¦light» < 20 && o.«saat¦hour» >= 6 && o.«saat¦hour» < 21;  // «Bitkinin de geceye ihtiyacı var.¦Plants need a night, too.»
  if (c.«pencere¦window») c.«isitici¦heater» = false;  // «Yasaklar en sonda: hiçbir kural onları geçemez.¦Bans come last, so no rule can override them.»
  return c;
}

// --- «Sera yerine model: gerçek sera için olc() algılayıcıları okur, uygula() röleleri sürer.¦A model instead of the greenhouse: for a real one, measure() reads sensors and act() drives relays.»
float «ic¦inside» = 15, «nem¦moisture» = 40;
int «dakika¦minute» = 0;

float «gunes¦sun»() {  // «6'da doğar, 20'de batar¦Rises at 6, sets at 20»
  float s = sin(PI * («dakika¦minute» - 360) / 840.0);
  return «dakika¦minute» > 360 && «dakika¦minute» < 1200 ? 100 * s : 0;
}

«Olcum¦Reading» «olc¦measure»() {
  return {«ic¦inside», «nem¦moisture», «gunes¦sun»(), «dakika¦minute» / 60};
}

void «uygula¦act»(const «Cikis¦Outputs» &c) {
  const float «ADIM¦STEP» = 5;  // «dakika¦minutes»
  float «dis¦outside» = 12 + 8 * sin(TWO_PI * («dakika¦minute» - 540) / 1440.0);
  float «isi¦heat» = «gunes¦sun»() * 0.0024 + («dis¦outside» - «ic¦inside») * (c.«pencere¦window» ? 0.03 : 0.008) + (c.«isitici¦heater» ? 0.12 : 0);
  «ic¦inside» += «isi¦heat» * «ADIM¦STEP»;
  «nem¦moisture» += (c.«pompa¦pump» ? 1.0 : -0.008 - «ic¦inside» * 0.0008) * «ADIM¦STEP»;
  «dakika¦minute» = («dakika¦minute» + 5) % 1440;
}
// ---

void setup() {
  Serial.begin(115200);
}

void loop() {
  static «Cikis¦Outputs» c = {false, false, false, false};
  «Olcum¦Reading» o = «olc¦measure»();
  c = «kararVer¦decide»(o, c);

  static int n = 0;
  if (n++ % 6 == 0) {  // «Yarım saatte bir satır¦One line every half hour»
    char s[24];
    snprintf(s, sizeof(s), "%02d:%02d  ", o.«saat¦hour», «dakika¦minute» % 60);
    Serial.print(s);
    Serial.print(o.«sicaklik¦temperature», 1);
    Serial.print(" C  «toprak %¦soil »");
    Serial.print(o.«toprak¦soil», 0);
    Serial.print("«¦ %»");
    Serial.print(c.«isitici¦heater» ? "  «ISITICI¦HEATER»" : "");
    Serial.print(c.«pencere¦window» ? "  «PENCERE¦WINDOW»" : "");
    Serial.print(c.«lamba¦lamp» ? "  «LAMBA¦LAMP»" : "");
    Serial.println(c.«pompa¦pump» ? "  «POMPA¦PUMP»" : "");
  }
  «uygula¦act»(c);
  delay(166);  // «288 adım = 48 saniye¦288 steps = 48 seconds»
}
