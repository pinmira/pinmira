name: «Sarsinti_Vurus_Adim¦Shake_Tap_Steps»
title: «Sarsıntı, çift vuruş ve adım sayar (MPU6050)¦Shock, double tap and step counter (MPU6050)»
cat: sensors
parts: «MPU6050 modülü (GY-521)¦MPU6050 module (GY-521)»
wiring: «VCC → 5V, GND → GND, SDA → SDA, SCL → SCL. Uno'da SDA A4, SCL A5'tir.¦VCC → 5V, GND → GND, SDA → SDA, SCL → SCL. On an Uno, SDA is A4 and SCL is A5.»
about: «Üç eksenin toplam büyüklüğü, modül nasıl tutulursa tutulsun dururken 1 g'dir; bütün işler bu tek sayıdan çıkar. Vuruş çok kısa bir iğnedir, adım yarım saniyelik bir tepedir. Adım ancak düzenli gelen dördüncü tepeden sonra sayılır: cebe koymak yürümek değildir. Çip yoksa program örnek bir kayıtla çalışır.¦Whichever way you hold the module, the total of the three axes is 1 g at rest; everything here comes from that one number. A tap is a very short spike, a step is a hump of half a second. Steps only count from the fourth regular hump on: putting it into a pocket is not walking. Without the chip the program works with a sample record.»
try: «Modülü cebine koyup 50 adım say, sonucu karşılaştır. Masaya iki kez hızlıca vur. Sonra ADIM_ESIK değerini 1,05 yap ve otururken bile adım çıktığını gör.¦Put the module into your pocket, count 50 steps and compare. Knock on the table twice, quickly. Then set STEP_LIMIT to 1.05 and see steps appear while you sit.»
---
#include <Wire.h>

const int «ADRES¦ADDRESS» = 0x68;
const float «SARSINTI¦SHOCK» = 3.0;                                    // g
const float «VURUS¦TAP» = 0.6;                                         // «g, iki okuma arasındaki sıçrama¦g, jump between two readings»
const float «ADIM_ESIK¦STEP_LIMIT» = 1.15, «ADIM_DIP¦STEP_LOW» = 1.05;  // «g, süzülmüş değer¦g, filtered value»
bool «ornek¦sample» = false;

bool «yaz¦writeRegister»(byte «yazmac¦register_», byte «deger¦value») {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(«yazmac¦register_»);
  Wire.write(«deger¦value»);
  return Wire.endTransmission() == 0;
}

// «0x6B = 0: uyan. 0x1C = 0x10: ±8 g; açılıştaki ±2 g vuruşta taşar.¦0x6B = 0: wake up. 0x1C = 0x10: ±8 g; the ±2 g after power-up is too small for a knock.»
bool «uyandir¦wakeUp»() { return «yaz¦writeRegister»(0x6B, 0) && «yaz¦writeRegister»(0x1C, 0x10); }

// «Örnek kayıt, 12 saniye: 6 s yürüyüş, çift vuruş, sert bir darbe, sessizlik¦Sample record of 12 seconds: 6 s of walking, a double tap, a hard knock, silence»
float «ornekIvme¦sampleForce»(unsigned long ms) {
  ms %= 12000;
  if (ms < 6000) return 1 + 0.35 * sin(ms * TWO_PI / 550);  // «Bir adım 0,55 saniye¦One step takes 0.55 seconds»
  if (ms / 5 == 7000 / 5 || ms / 5 == 7250 / 5) return 2.2;
  if (ms / 5 == 9000 / 5) return 3.8;
  return 1;
}

float «ivme¦force»() {
  if («ornek¦sample») return «ornekIvme¦sampleForce»(millis());
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(0x3B);
  if (Wire.endTransmission(false) != 0 || Wire.requestFrom(«ADRES¦ADDRESS», 6) != 6) return -1;
  float t = 0;
  for (byte i = 0; i < 3; i++) {
    byte «yuksek¦high» = Wire.read();
    int16_t v = «yuksek¦high» << 8 | Wire.read();
    t += (v / 4096.0) * (v / 4096.0);  // «±8 g aralığında 4096 = 1 g¦In the ±8 g range 4096 = 1 g»
  }
  return sqrt(t);
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
  «ornek¦sample» = !«uyandir¦wakeUp»();
  Serial.println(«ornek¦sample» ? "«MPU6050 yok: ornek kayitla calisiyor¦no MPU6050: working with a sample record»" : "«hazir¦ready»");
}

void loop() {
  static unsigned long «sonraki¦next» = 0, «sonVurus¦lastTap» = 0, «sonAdim¦lastStep» = 0, «sonSarsinti¦lastShock» = 0;
  static float «onceki¦before» = 1, «suzulmus¦smooth» = 1;
  static bool «tepede¦onTop» = false;
  static unsigned int «adim¦steps» = 0;
  static byte «ritim¦rhythm» = 0;

  if ((long)(millis() - «sonraki¦next») < 0) return;
  «sonraki¦next» += 5;  // «Saniyede 200 okuma: bir vuruş 10 ms bile sürmez.¦200 readings a second: a tap does not even last 10 ms.»
  unsigned long t = millis();
  float g = «ivme¦force»();
  if (g < 0) {
    Serial.println("«MPU6050 kablosu cikti¦MPU6050 came loose»");
    delay(1000);
    «uyandir¦wakeUp»();  // «Kablo takılınca ölçmeye devam et. Örnek kayda yalnız açılışta geçilir.¦Go on measuring once the wire is back. Only the start decides about the sample record.»
    «sonraki¦next» = millis();
    return;
  }

  bool «igne¦spike» = fabs(g - «onceki¦before») > «VURUS¦TAP»;
  «onceki¦before» = g;
  if (g > «SARSINTI¦SHOCK» && t - «sonSarsinti¦lastShock» > 1000) {
    «sonSarsinti¦lastShock» = t;
    «sonVurus¦lastTap» = 0;
    Serial.print("«SARSINTI, g¦SHOCK, g»: ");
    Serial.println(g, 1);
  } else if («igne¦spike» && t - «sonSarsinti¦lastShock» > 500 && t - «sonVurus¦lastTap» > 80) {  // «80 ms: aynı vuruşun yankısı¦80 ms: echo of the same tap»
    if (t - «sonVurus¦lastTap» < 500) {
      Serial.println("«cift vurus¦double tap»");
      «sonVurus¦lastTap» = 0;
    } else {
      «sonVurus¦lastTap» = t;
    }
  }

  «suzulmus¦smooth» += (g - «suzulmus¦smooth») * 0.08;  // «İğneleri siler, yavaş tepeleri bırakır.¦Removes the spikes and leaves the slow humps.»
  if (!«tepede¦onTop» && «suzulmus¦smooth» > «ADIM_ESIK¦STEP_LIMIT») {
    «tepede¦onTop» = true;
    unsigned long «ara¦gap» = t - «sonAdim¦lastStep»;
    «sonAdim¦lastStep» = t;
    «ritim¦rhythm» = «ara¦gap» > 250 && «ara¦gap» < 1500 ? min(«ritim¦rhythm» + 1, 4) : 0;  // «Kimse saniyede dörtten çok adım atmaz.¦Nobody takes more than four steps a second.»
    if («ritim¦rhythm» == 3) «adim¦steps» += 4;  // «Ritim tuttu: bekletilen ilk adımlar da sayılır.¦The rhythm holds: the first steps count now as well.»
    else if («ritim¦rhythm» > 3) «adim¦steps»++;
    if («ritim¦rhythm» >= 3) {
      Serial.print("«adim¦steps»: ");
      Serial.println(«adim¦steps»);
    }
  } else if («suzulmus¦smooth» < «ADIM_DIP¦STEP_LOW») {
    «tepede¦onTop» = false;
  }
}
