name: «Dogru_Uydur¦Line_Fit»
title: «Ölçümlerden en iyi doğru¦The best line through your readings»
cat: math
about: «Bir algılayıcıyı iki noktayla ayarlarsan, o iki ölçümün hatası her yere yayılır. En küçük kareler yöntemi bütün noktalara en yakın doğruyu bulur; tek bir hatalı ölçüm sonucu az etkiler ve hangi noktanın uymadığı da görünür.¦If you calibrate a sensor with two points, the error of those two readings goes everywhere. The method of least squares finds the line that is closest to all of the points; a single bad reading matters little, and you also see which one does not fit.»
try: «Tablodaki bir y değerini 10 değiştir: r2 düşer ve o noktanın sapması öne çıkar. Sonra kendi ölçümlerini yaz.¦Change one y value in the table by 10: r2 drops and the deviation of that point stands out. Then fill in readings of your own.»
---
struct «Nokta¦Point» {
  float x, y;  // «x: analogRead() değeri, y: gerçek ağırlık (gram)¦x: value of analogRead(), y: true weight in grams»
};
const «Nokta¦Point» «OLCUM¦DATA»[] = {{103, 0}, {181, 50}, {262, 100}, {338, 150}, {421, 200}, {497, 250}, {580, 300}, {655, 350}};
const int N = sizeof(«OLCUM¦DATA») / sizeof(«OLCUM¦DATA»[0]);

struct «Dogru¦Line» {
  float «egim¦slope», «kesme¦offset», r2;  // «r2 = 1: bütün noktalar tam doğrunun üstünde¦r2 = 1: all points lie exactly on the line»
};

«Dogru¦Line» «uydur¦fit»(const «Nokta¦Point» *p, int n) {
  float mx = 0, my = 0;
  for (int i = 0; i < n; i++) {
    mx += p[i].x / n;
    my += p[i].y / n;
  }
  // «Toplamlar ortalamadan uzaklıklarla alınır: büyük sayıların karesi float'ın basamaklarını tüketirdi.¦The sums use the distance from the mean: squares of large numbers would use up the digits of a float.»
  float sxx = 0, sxy = 0, syy = 0;
  for (int i = 0; i < n; i++) {
    float dx = p[i].x - mx, dy = p[i].y - my;
    sxx += dx * dx;
    sxy += dx * dy;
    syy += dy * dy;
  }
  «Dogru¦Line» d;
  d.«egim¦slope» = sxy / sxx;
  d.«kesme¦offset» = my - d.«egim¦slope» * mx;
  d.r2 = sxy * sxy / (sxx * syy);
  return d;
}

void setup() {
  Serial.begin(115200);
  «Dogru¦Line» d = «uydur¦fit»(«OLCUM¦DATA», N);
  Serial.print("y = ");
  Serial.print(d.«egim¦slope», 5);
  Serial.print(" * x + ");
  Serial.print(d.«kesme¦offset», 3);
  Serial.print("     r2 = ");
  Serial.println(d.r2, 5);

  Serial.println("x\t«gercek¦true»\t«dogru¦line»\t«sapma¦off»");
  for (const «Nokta¦Point» &p : «OLCUM¦DATA») {
    float y = d.«egim¦slope» * p.x + d.«kesme¦offset»;
    Serial.print(p.x, 0);
    Serial.print('\t');
    Serial.print(p.y, 0);
    Serial.print('\t');
    Serial.print(y, 1);
    Serial.print('\t');
    Serial.println(y - p.y, 1);
  }
}

void loop() {}
