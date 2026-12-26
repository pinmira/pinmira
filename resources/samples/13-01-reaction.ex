name: «Tepki_Oyunu¦Reaction_Game»
title: «Tepki süresi oyunu¦Reaction game»
cat: games
parts: «Düğme¦Push button»
wiring: «Pin 2 → düğme → GND¦Pin 2 → button → GND»
about: «Kart üstündeki ışık yanınca düğmeye bas; süreni milisaniye olarak görürsün. Işığı beklemeden basmak ve 100 ms'den kısa süreler sayılmaz: insan gözünün ve elinin bu kadar hızlı olması beklenmez, yalnız tahmin etmişsindir.¦Press the button when the light on the board comes on, and see your time in milliseconds. Pressing before the light does not count, nor does anything under 100 ms: eye and hand are not that fast, so it was a guess.»
try: «İki kişi sırayla oynayın. Sonra ışık yerine pin 8'e bir buzzer bağla: sese verilen tepki genelde daha hızlıdır.¦Take turns with a friend. Then use a buzzer on pin 8 instead of the light: most people react faster to sound.»
---
const int «DUGME¦BUTTON» = 2;
unsigned long «rekor¦best» = 0;

bool «basili¦pressed»() {
  return digitalRead(«DUGME¦BUTTON») == LOW;
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(«DUGME¦BUTTON», INPUT_PULLUP);
  Serial.begin(115200);
  Serial.println("«Baslamak icin dugmeye bas¦Press the button to start»");
  while (!«basili¦pressed»()) {}
  randomSeed(micros());  // «İlk basışın anı her seferinde başkadır; bekleme süreleri ezberlenemez.¦The moment of the first press is always different, so nobody can learn the waiting times.»
}

void loop() {
  while («basili¦pressed»()) {}  // «Parmağını kaldırana kadar bekle.¦Wait until the finger is off.»
  Serial.println("«Hazir ol...¦Get ready...»");
  delay(50);

  unsigned long «bas¦start» = millis(), «bekleme¦wait» = random(1000, 4000);
  while (millis() - «bas¦start» < «bekleme¦wait») {
    if («basili¦pressed»()) {
      Serial.println("«Cok erken! Isigi bekle.¦Too early! Wait for the light.»");
      return;
    }
  }

  digitalWrite(LED_BUILTIN, HIGH);
  «bas¦start» = millis();
  while (!«basili¦pressed»() && millis() - «bas¦start» < 2000) {}
  unsigned long «sure¦time» = millis() - «bas¦start»;
  digitalWrite(LED_BUILTIN, LOW);

  if («sure¦time» >= 2000) {
    Serial.println("«Uyudun mu?¦Are you asleep?»");
  } else if («sure¦time» < 100) {
    Serial.println("«Bu bir tahmindi, sayilmaz.¦That was a guess, it does not count.»");
  } else {
    Serial.print(«sure¦time»);
    Serial.print(" ms");
    if («rekor¦best» == 0 || «sure¦time» < «rekor¦best») {
      «rekor¦best» = «sure¦time»;
      Serial.print("  «yeni rekor!¦new record!»");
    }
    Serial.println();
  }
  delay(300);
}
