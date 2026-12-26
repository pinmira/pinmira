name: «Cizgi_Izleyen¦Line_Follower»
title: «Çizgi izleyen robot (model)¦Line-following robot (model)»
cat: motors
about: «Beş ışık algılayıcısı çizginin robotun altında nerede olduğunu söyler. Yalnız “sağda” ya da “solda” demek robotu sallar; ağırlıklı ortalama ise ne kadar kaydığını verir ve iki tekerleğin hızı buna göre ayarlanır. Robot ve pist burada küçük bir modeldir.¦Five light sensors tell where the line is under the robot. Knowing only “left” or “right” makes a robot wobble; the weighted mean tells how far it is off, and the speed of the two wheels follows from that. Robot and track are a small model here.»
try: «Kd değerini 0 yap: çizgi monitörde sağa sola salınır. Gerçek robotta algilayicilar() içine beş analogRead(), motorlar() içine iki analogWrite() koyarsın.¦Set Kd to 0 and the line swings from side to side in the monitor. On a real robot, put five analogRead() into sensors() and two analogWrite() into motors().»
---
const int N = 5;
const float Kp = 0.9, Kd = 0.25;
const int «HIZ¦SPEED» = 60;    // «Düz yolda iki tekerleğin gücü, %¦Power of both wheels on a straight, in %»
const float DT = 0.02;         // «saniye¦seconds»

// --- «Model: pist kıvrılır, tekerlek farkı robotu döndürür. Uzunluklar cm.¦Model: the track bends, and the difference of the wheels turns the robot. Lengths in cm.»
float «zaman¦time_» = 0, x = 0, «aci¦angle» = 0;  // «Robotun yeri ve yönü¦Place and heading of the robot»

float «cizgiYeri¦linePlace»() {
  return 12 * sin(«zaman¦time_» * 0.7) + 4 * sin(«zaman¦time_» * 1.9);
}

void «algilayicilar¦sensors»(int *«okuma¦reading») {  // «0: beyaz zemin, 100: siyah çizgi¦0: white floor, 100: black line»
  for (int i = 0; i < N; i++) {
    float «uzak¦distance» = «cizgiYeri¦linePlace»() - x - (i - 2) * 1.5;  // «Algılayıcılar 1,5 cm arayla¦The sensors are 1.5 cm apart»
    «okuma¦reading»[i] = 100 * exp(-«uzak¦distance» * «uzak¦distance»);
  }
}

void «motorlar¦motors»(int «sol¦left», int «sag¦right») {
  «aci¦angle» += («sol¦left» - «sag¦right») * 0.06 * DT;
  x += sin(«aci¦angle») * («sol¦left» + «sag¦right») / 2 * 0.5 * DT;
  «zaman¦time_» += DT;
}
// ---

// «Çizginin yeri: -200 en solda, 0 ortada, 200 en sağda. Çizgi görünmüyorsa son görüldüğü yan.¦Place of the line: -200 far left, 0 centre, 200 far right. If it is out of sight, the side where it was last seen.»
int «konumBul¦findPosition»(const int *«okuma¦reading») {
  static int «son¦last» = 0;
  long «agirlikli¦weighted» = 0, «toplam¦sum» = 0;
  for (int i = 0; i < N; i++) {
    «agirlikli¦weighted» += (i - 2) * 100L * «okuma¦reading»[i];
    «toplam¦sum» += «okuma¦reading»[i];
  }
  if («toplam¦sum» < 20) return «son¦last» > 0 ? 200 : -200;
  return «son¦last» = «agirlikli¦weighted» / «toplam¦sum»;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  static int «onceki¦last» = 0, n = 0;
  int «okuma¦reading»[N];
  «algilayicilar¦sensors»(«okuma¦reading»);
  int «konum¦position» = «konumBul¦findPosition»(«okuma¦reading»);
  int «fark¦steer» = Kp * «konum¦position» + Kd * («konum¦position» - «onceki¦last») / DT * 0.1;
  «onceki¦last» = «konum¦position»;

  int «sol¦left» = constrain(«HIZ¦SPEED» + «fark¦steer» / 2, 0, 100), «sag¦right» = constrain(«HIZ¦SPEED» - «fark¦steer» / 2, 0, 100);
  «motorlar¦motors»(«sol¦left», «sag¦right»);

  if (++n % 5 == 0) {  // «Beş algılayıcı bir resim olur: # çizgi, . zemin¦The five sensors make a picture: # line, . floor»
    for (int v : «okuma¦reading») Serial.print(v > 60 ? '#' : v > 20 ? '+' : '.');
    Serial.print("  «sol¦left» ");
    Serial.print(«sol¦left»);
    Serial.print("  «sag¦right» ");
    Serial.println(«sag¦right»);
  }
  delay(DT * 1000);
}
