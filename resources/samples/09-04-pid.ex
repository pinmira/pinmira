name: «PID_Isitici¦PID_Heater»
title: «PID ile sıcaklık denetimi¦Temperature control with PID»
cat: design
about: «Gerçek bir ısıtıcı yerine küçük bir model kullanır; bu yüzden hiçbir şey bağlamadan denetimin nasıl davrandığını görürsün.¦Uses a small model instead of a real heater, so you can see how the controller behaves without connecting anything.»
try: «Grafiği aç. Kp değerini 60 yap: hedefi aşar ve salınır. Ki değerini 0 yap: hedefe tam varamaz.¦Open the plotter. Set Kp to 60: it overshoots and swings. Set Ki to 0: it never quite gets there.»
---
const float Kp = 12, Ki = 0.8, Kd = 6, dt = 0.1;
float «sicaklik¦temperature» = 20, «toplam¦integral» = 0, «onceki¦last» = 20;

// «Isıtıcının modeli: güç ısıtır, oda soğutur.¦Model of the heater: power warms, the room cools.»
void model(float «guc¦power») {
  «sicaklik¦temperature» += («guc¦power» * 0.05 - («sicaklik¦temperature» - 20) * 0.04) * dt;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  float «hedef¦target» = (millis() / 20000) % 2 ? 45 : 60;
  float «hata¦error» = «hedef¦target» - «sicaklik¦temperature»;
  float d = («sicaklik¦temperature» - «onceki¦last») / dt;  // «Ölçümün eğimi: hedef değişince sıçramaz.¦Slope of the measurement: no jump when the target changes.»
  «onceki¦last» = «sicaklik¦temperature»;

  float «cikis¦output» = Kp * «hata¦error» + Ki * «toplam¦integral» - Kd * d;
  // «Çıkış sınıra dayandıysa toplamı büyütme; yoksa hedefi çok aşar.¦Do not add up while the output is at its limit, or it overshoots badly.»
  if ((«cikis¦output» < 100 || «hata¦error» < 0) && («cikis¦output» > 0 || «hata¦error» > 0)) «toplam¦integral» += «hata¦error» * dt;
  «cikis¦output» = constrain(«cikis¦output», 0, 100);
  model(«cikis¦output»);

  Serial.print("«hedef¦target»:");
  Serial.print(«hedef¦target»);
  Serial.print(" «sicaklik¦temperature»:");
  Serial.print(«sicaklik¦temperature»);
  Serial.print(" «guc¦power»:");
  Serial.println(«cikis¦output»);
  delay(dt * 1000 / 5);  // «Model beş kat hızlı çalışır.¦The model runs five times faster.»
}
