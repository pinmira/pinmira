name: «Ton_Algilama¦Tone_Detector»
title: «Sesteki tonu bul (Goertzel)¦Find a tone in a sound (Goertzel)»
cat: math
about: «Bütün frekansları hesaplayan bir FFT yerine yalnız merak edilen tonlara bakar; her ton için ölçüm başına bir çarpma yeter. Telefon tuşlarını ve düdük sesini tanımanın hafif yolu budur. Program kendi deneme sesini üretir.¦Instead of an FFT that works out every frequency, it looks only at the tones of interest; one multiplication per sample and tone is enough. A light way to recognise phone keys or a whistle. The program makes its own test sound.»
try: «GURULTU değerini 200 yap: gürültü sesten yüksek olsa da ton bulunur. Gerçek ses için DENEME'yi false yap ve A0'a bir mikrofon modülü bağla.¦Set NOISE to 200: the tone is found although the noise is louder. For real sound set TEST to false and connect a microphone module to A0.»
---
const bool «DENEME¦TEST» = true;
const int «GURULTU¦NOISE» = 40;
const int N = 80;  // «Pencere: 80 ölçüm = 20 ms. Uzadıkça yakın tonlar daha iyi ayrılır.¦Window: 80 samples = 20 ms. The longer, the better close tones are told apart.»
const float «HIZ¦RATE» = 4000;  // «Saniyede ölçüm¦Samples per second»
const int «TON¦TONE»[] = {500, 800, 1200};  // «HIZ / N = 50 Hz'in katları: pencereye tam sayıda dalga sığar.¦Multiples of RATE / N = 50 Hz: a whole number of waves fits into the window.»
int «ornek¦samples»[N];

void «topla¦record»() {
  int «calan¦playing» = «TON¦TONE»[millis() / 1000 % 3];
  unsigned long «sira¦due» = micros();
  for (int i = 0; i < N; i++) {
    if («DENEME¦TEST») {
      «ornek¦samples»[i] = 512 + 100 * sin(2 * PI * «calan¦playing» * i / «HIZ¦RATE») + random(-«GURULTU¦NOISE», «GURULTU¦NOISE» + 1);
    } else {
      while ((long)(micros() - «sira¦due») < 0) {}
      «sira¦due» += 1000000 / «HIZ¦RATE»;
      «ornek¦samples»[i] = analogRead(A0);
    }
  }
}

// «hz frekansındaki dalganın genliği¦Amplitude of the wave at the frequency hz»
float «genlik¦amplitude»(int hz) {
  float k = 2 * cos(2 * PI * hz / «HIZ¦RATE»), a = 0, b = 0;
  for (int x : «ornek¦samples») {
    float «yeni¦next» = x + k * a - b;
    b = a;
    a = «yeni¦next»;
  }
  return 2 * sqrt(max(0.0f, a * a + b * b - k * a * b)) / N;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  «topla¦record»();
  int «bulunan¦found» = 0;
  float «enGuclu¦strongest» = 30;  // «Bundan zayıfı ton sayma.¦Anything weaker is not a tone.»
  for (int hz : «TON¦TONE») {
    float g = «genlik¦amplitude»(hz);
    if (g > «enGuclu¦strongest») {
      «enGuclu¦strongest» = g;
      «bulunan¦found» = hz;
    }
    Serial.print(hz);
    Serial.print("Hz:");
    Serial.print(g, 0);
    Serial.print(' ');
  }
  Serial.print(" -> ");
  Serial.println(«bulunan¦found»);
  delay(200);
}
