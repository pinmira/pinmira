name: «Tas_Kagit_Makas¦Rock_Paper_Scissors»
title: «Seni öğrenen taş, kâğıt, makas¦Rock, paper, scissors that learns you»
cat: games
about: «İnsanlar rastgele oynadığını sanır ama alışkanlıkları vardır: örneğin kaybedince hep aynı değişikliği yapar. Program her hamlenden sonra en sık ne oynadığını sayar ve buna karşı oynar. Seçimini sen yazmadan önce yapar; hile yoktur.¦People think they play at random, but they have habits, such as always making the same change after losing. The program counts what you play most often after each of your moves and plays against it. It chooses before you type, so there is no cheating.»
try: «Önce 30 el düşünmeden oyna ve yüzdelere bak. Sonra hamlelerini bir zarla seç: bilgisayarın üstünlüğü kaybolur.¦Play 30 rounds without thinking and look at the percentages. Then let a die choose your moves: the advantage of the computer is gone.»
---
const char «TUS¦KEYS»[] = "«tkm¦rps»";  // «taş, kâğıt, makas: her birini sıradaki yener¦rock, paper, scissors: each is beaten by the next»
const char *const «AD¦NAME»[] = {"«tas¦rock»", "«kagit¦paper»", "«makas¦scissors»"};

int «sonra¦after»[3][3];       // «[önceki hamlen][bundan sonraki hamlen]: kaç kez¦[your last move][your move after it]: how often»
int «onceki¦last» = -1;
int «sonuc¦result»[3];         // «Berabere, sen, bilgisayar¦Draw, you, computer»
int «secim¦choice» = 0;

int «sec¦choose»() {
  if («onceki¦last» < 0) return random(3);
  const int *n = «sonra¦after»[«onceki¦last»];
  int «tahmin¦guess» = random(3);  // «Eşitlikte hep aynısını seçmesin.¦So that a tie does not always give the same choice.»
  for (int i = 0; i < 3; i++)
    if (n[i] > n[«tahmin¦guess»]) «tahmin¦guess» = i;
  return («tahmin¦guess» + 1) % 3;  // «Beklenen hamleyi yenen¦The one that beats the expected move»
}

void setup() {
  Serial.begin(115200);
  Serial.println("«t: tas, k: kagit, m: makas. Ben sectim, sen?¦r: rock, p: paper, s: scissors. I have chosen, and you?»");
}

void loop() {
  if (!Serial.available()) return;
  char c = tolower(Serial.read());
  const char *p = strchr(«TUS¦KEYS», c);
  if (!c || !p) return;
  int «sen¦you» = p - «TUS¦KEYS»;

  int k = («sen¦you» - «secim¦choice» + 3) % 3;  // «0 berabere, 1 sen, 2 bilgisayar¦0 draw, 1 you, 2 computer»
  «sonuc¦result»[k]++;
  int n = «sonuc¦result»[0] + «sonuc¦result»[1] + «sonuc¦result»[2];
  Serial.print("«sen¦you» ");
  Serial.print(«AD¦NAME»[«sen¦you»]);
  Serial.print(", «ben¦me» ");
  Serial.print(«AD¦NAME»[«secim¦choice»]);
  Serial.print(k == 0 ? "«: berabere¦: draw»" : k == 1 ? "«: sen kazandin¦: you win»" : "«: ben kazandim¦: I win»");
  Serial.print("   («sen %¦you »");
  Serial.print(«sonuc¦result»[1] * 100L / n);
  Serial.print("«, ben %¦%, me »");
  Serial.print(«sonuc¦result»[2] * 100L / n);
  Serial.print("«, n = ¦%, n = »");
  Serial.print(n);
  Serial.println(")");

  if («onceki¦last» >= 0) «sonra¦after»[«onceki¦last»][«sen¦you»]++;
  else randomSeed(micros());
  «onceki¦last» = «sen¦you»;
  «secim¦choice» = «sec¦choose»();  // «Bir sonraki el için şimdiden¦For the next round, already now»
}
