name: «Kalman_Suzgeci¦Kalman_Filter»
title: «Tek boyutlu Kalman süzgeci¦One-dimensional Kalman filter»
cat: math
about: «Süzgeç hem bir tahmin hem de o tahminin ne kadar belirsiz olduğunu tutar. Başta ölçüme inanır ve hemen yaklaşır; emin oldukça yeni ölçümlere daha az kapılır. Hızlı başlayıp sonra düz gitmesi bundandır.¦The filter keeps an estimate and also how uncertain that estimate is. At first it trusts the measurement and closes in at once; the surer it gets, the less a new measurement moves it. That is why it starts fast and then runs smooth.»
try: «Grafiği aç. Q değerini 1 yap: gerçek değer değişince çabuk yetişir ama daha çok titrer. 0.001 yap: dümdüz ama çok geç kalır.¦Open the plotter. Set Q to 1: it follows a change quickly but trembles more. Set it to 0.001: very smooth, but far too late.»
---
const float R = 25;    // «Ölçüm gürültüsünün varyansı: sapma 5, karesi 25¦Variance of the measurement noise: deviation 5, squared 25»
const float Q = 0.05;  // «Gerçek değerin bir adımda ne kadar oynayabileceği (varyans)¦How much the true value may move in one step (variance)»

float x = 0;     // «Tahmin¦Estimate»
float p = 1000;  // «Tahminin belirsizliği: başta hiçbir şey bilinmiyor.¦Uncertainty of the estimate: nothing is known at the start.»
float k = 0;     // «Kazanç: 1 ölçüme, 0 tahmine güven¦Gain: 1 trusts the measurement, 0 the estimate»

void kalman(float «olcum¦measurement») {
  p += Q;  // «Zaman geçti, belirsizlik biraz arttı.¦Time has passed, a little more uncertain.»
  k = p / (p + R);
  x += k * («olcum¦measurement» - x);
  p *= 1 - k;  // «Ölçüm bilgi getirdi, belirsizlik azaldı.¦The measurement told something, less uncertain.»
}

// «Çan eğrisine yakın gürültü, sapması yaklaşık 5: bağımsız 12 rastgele sayının toplamı¦Noise close to a bell curve with a deviation of about 5: the sum of 12 independent random numbers»
float «gurultu¦noise»() {
  long «toplam¦sum» = 0;
  for (int i = 0; i < 12; i++) «toplam¦sum» += random(-100, 101);
  return «toplam¦sum» / 40.0;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  float «gercek¦truth» = (millis() / 6000) % 2 ? 130 : 100;
  float «olcum¦measurement» = «gercek¦truth» + «gurultu¦noise»();
  kalman(«olcum¦measurement»);

  Serial.print("«olcum¦measurement»:");
  Serial.print(«olcum¦measurement»);
  Serial.print(" «tahmin¦estimate»:");
  Serial.print(x);
  Serial.print(" «gercek¦truth»:");
  Serial.print(«gercek¦truth»);
  Serial.print(" «kazanc¦gain»:");
  Serial.println(k, 3);
  delay(20);
}
