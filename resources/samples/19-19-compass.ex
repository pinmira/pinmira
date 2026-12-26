name: «Pusula¦Compass»
title: «Pusula: mıknatısı tanı, kuzeyi bul (QMC5883L)¦Compass: know the magnets around you, find north (QMC5883L)»
cat: sensors
parts: «QMC5883L pusula modülü (GY-271)¦QMC5883L compass module (GY-271)»
wiring: «VCC → 5V, GND → GND, SDA → SDA, SCL → SCL. Uno'da SDA A4, SCL A5'tir.¦VCC → 5V, GND → GND, SDA → SDA, SCL → SCL. On an Uno, SDA is A4 and SCL is A5.»
about: «Dünya'nın alanı çok zayıftır; yakındaki bir vida, hoparlör ya da motor onu bastırır. Kartla birlikte dönen bir mıknatıs ölçümleri kaydırır: modülü düz tutup döndürürsen noktalar merkezi kaymış bir çember çizer. Program 20 saniyelik bir turda çemberin merkezini bulur ve çıkarır; geriye yalnız Dünya kalır. Modül yoksa kaymış bir örnekle çalışır.¦The field of the Earth is very weak, and a screw, loudspeaker or motor nearby drowns it. A magnet that turns together with the board shifts the readings: hold the module level, turn it round, and the points draw a circle whose centre has moved. In a turn of 20 seconds the program finds this centre and takes it away; only the Earth is left. Without a module it works with a shifted sample.»
try: «Tur bitince telefonundaki pusulayla karşılaştır. Sonra modülün altına bir vida yapıştır: açı bozulur; k gönderip yeniden döndürünce düzelir. Modülü eğince neden yanıldığını düşün.¦After the turn, compare it with the compass in your phone. Then stick a screw under the module: the angle goes wrong; send k and turn it again to repair that. Think about why it errs when you tilt it.»
---
#include <Wire.h>

const int «ADRES¦ADDRESS» = 0x0D;    // «Eski HMC5883L 0x1E'de, yeni QMC5883P 0x2C'dedir; onların yazmaçları başkadır.¦The old HMC5883L is at 0x1E and the newer QMC5883P at 0x2C; their registers are different.»
const float «SAPMA¦DECLINATION» = 0;  // «Gerçek kuzey ile pusula kuzeyi arasındaki derece (manyetik sapma), doğuya artı, batıya eksi; şehrinin değerine internetten bak¦Degrees between true north and compass north (magnetic declination), plus to the east and minus to the west; look up the value for your town»
const char *const «YON¦DIRECTION»[] = {"«K¦N»", "«KD¦NE»", "«D¦E»", "«GD¦SE»", "«G¦S»", "«GB¦SW»", "«B¦W»", "«KB¦NW»"};
bool «ornek¦sample» = false;
float «ortaX¦centreX», «ortaY¦centreY», «olcekY¦scaleY» = 1;

bool «yaz¦writeRegister»(byte «yazmac¦register_», byte «deger¦value») {
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(«yazmac¦register_»);
  Wire.write(«deger¦value»);
  return Wire.endTransmission() == 0;
}

bool «oku¦readField»(float &x, float &y) {
  if («ornek¦sample») {  // «Merkezi kaymış, biraz ezik bir çember: 9 saniyede bir tur¦A circle with a shifted centre, slightly flattened: one turn in 9 seconds»
    float a = millis() * TWO_PI / 9000;
    x = 850 + 1200 * cos(a);
    y = -400 + 1100 * sin(a);
    return true;
  }
  Wire.beginTransmission(«ADRES¦ADDRESS»);
  Wire.write(0);
  if (Wire.endTransmission(false) != 0 || Wire.requestFrom(«ADRES¦ADDRESS», 6) != 6) return false;
  int16_t v[3];
  for (int16_t &s : v) {  // «Bu çip önce düşük baytı yollar.¦This chip sends the low byte first.»
    byte «dusuk¦low» = Wire.read();
    s = Wire.read() << 8 | «dusuk¦low»;
  }
  x = v[0];
  y = v[1];
  return true;
}

void «ayarla¦calibrate»() {
  float x, y, «enAzX¦minX» = 1e6, «enCokX¦maxX» = -1e6, «enAzY¦minY» = 1e6, «enCokY¦maxY» = -1e6;
  Serial.println("«Modulu masada duz tutup 20 saniyede yavasca iki tur dondur¦Keep the module level on the table and turn it slowly, two rounds in 20 seconds»");
  for (unsigned long «bas¦start» = millis(); millis() - «bas¦start» < 20000; delay(20)) {
    if (!«oku¦readField»(x, y)) continue;
    «enAzX¦minX» = min(«enAzX¦minX», x);
    «enCokX¦maxX» = max(«enCokX¦maxX», x);
    «enAzY¦minY» = min(«enAzY¦minY», y);
    «enCokY¦maxY» = max(«enCokY¦maxY», y);
  }
  float «capX¦widthX» = «enCokX¦maxX» - «enAzX¦minX», «capY¦widthY» = «enCokY¦maxY» - «enAzY¦minY»;
  if («capX¦widthX» < 500 || «capY¦widthY» < 500) {
    Serial.println("«olmadi: modul donmedi ya da okunmadi (k: yeniden)¦failed: the module was not turned or not read (k: again)»");
    return;
  }
  «ortaX¦centreX» = («enCokX¦maxX» + «enAzX¦minX») / 2;
  «ortaY¦centreY» = («enCokY¦maxY» + «enAzY¦minY») / 2;
  «olcekY¦scaleY» = «capX¦widthX» / «capY¦widthY»;  // «Ezik çemberi yuvarlat.¦Makes the flattened circle round.»
  Serial.print("«merkez¦centre» ");
  Serial.print(«ortaX¦centreX», 0);
  Serial.print(", ");
  Serial.println(«ortaY¦centreY», 0);
}

void setup() {
  Serial.begin(115200);
  Wire.begin();
  // «0x0B = 1: üreticinin önerdiği ayar. 0x09 = 0x1D: 512 örnek, ±8 gauss, saniyede 200, sürekli¦0x0B = 1: what the maker recommends. 0x09 = 0x1D: 512 samples, ±8 gauss, 200 per second, running all the time»
  «ornek¦sample» = !«yaz¦writeRegister»(0x0B, 1) || !«yaz¦writeRegister»(0x09, 0x1D);
  Serial.println(«ornek¦sample» ? "«0x0D'de modul yok: ornekle calisiyor¦no module at 0x0D: working with a sample»" : "«hazir¦ready»");
  «ayarla¦calibrate»();
}

void loop() {
  if (Serial.read() == 'k') «ayarla¦calibrate»();
  float x, y;
  if (!«oku¦readField»(x, y)) {
    Serial.println("«okunamadi: kablolara bak¦cannot read: check the wires»");
    delay(1000);
    return;
  }
  // «Modülün X oku nereye bakıyor? Parçalı yüz üstteyken Y oku X'in solundadır; açı bu yüzden saat yönünde artar.¦Where does the X arrow of the module point? With the parts facing up, the Y arrow is to the left of X, so the angle grows clockwise.»
  float «aci¦angle» = atan2((y - «ortaY¦centreY») * «olcekY¦scaleY», x - «ortaX¦centreX») * RAD_TO_DEG + «SAPMA¦DECLINATION»;
  int d = lround(«aci¦angle» + 720) % 360;
  Serial.print(d);
  Serial.print(' ');
  Serial.println(«YON¦DIRECTION»[(d + 22) / 45 % 8]);
  delay(200);
}
