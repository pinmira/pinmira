name: «Pico_ve_Pico2_Yarisi¦Pico_and_Pico2_Race»
title: «Pico ve Pico 2: Ondalıklı hesapta kim ne kadar hızlı?¦Pico and Pico 2: Who is how fast with decimals?»
cat: families
boards: pico
about: «Aynı Mandelbrot resmi üç ayrı sayı türüyle hesaplanır ve süreler ölçülür. RP2040'ta ondalık birimi yoktur: float ve double yazılımla hesaplanır. RP2350'nin Arm çekirdeğinde float için bir donanım, double için bir yardımcı işlemci vardır. Hangi türün uygun olduğu karta göre değişir; tahmin etme, ölç.¦The same Mandelbrot picture is computed with three kinds of numbers and timed. The RP2040 has no unit for decimals: float and double are done in software. The Arm core of the RP2350 has hardware for float and a coprocessor for double. Which type suits best depends on the board; do not guess, measure.»
try: «Programı iki karta da yükle ve süreleri karşılaştır. Pico 2'de CPU Architecture menüsünden RISC-V seç: o çekirdekte ondalık birimi yoktur. Resmi büyütmek için GENISLIK değerini küçült.¦Upload it to both boards and compare the times. On a Pico 2 choose RISC-V in the CPU Architecture menu: that core has no unit for decimals. Make SPAN smaller to zoom in.»
---
const int «SUTUN¦COLS» = 72, «SATIR¦ROWS» = 26, «TUR¦ROUNDS» = 256;
const double «ORTA_X¦MID_X» = -0.6, «GENISLIK¦SPAN» = 3.2;  // «Resmin ortası ve genişliği¦Middle and width of the picture»

// «Nokta kaç turda kaçıyor? float ve double için aynı kod¦After how many rounds does the point escape? The same code for float and double»
template <typename T> int «kac¦escape»(double sx, double sy) {
  T cx = sx, cy = sy, x = 0, y = 0;
  for (int n = 0; n < «TUR¦ROUNDS»; n++) {
    T xx = x * x, yy = y * y;
    if (xx + yy > 4) return n;
    y = 2 * x * y + cy;
    x = xx - yy + cx;
  }
  return «TUR¦ROUNDS»;
}

// «Tam sayıyla: 28 biti kesir. Her kartta çalışır ama aralığı dardır (±8).¦With integers: 28 bits are the fraction. Works on every board, but its range is narrow (±8).»
template <> int «kac¦escape»<int32_t>(double sx, double sy) {
  const int32_t cx = sx * (1 << 28), cy = sy * (1 << 28);
  int32_t x = 0, y = 0;
  for (int n = 0; n < «TUR¦ROUNDS»; n++) {
    int64_t xx = (int64_t)x * x >> 28, yy = (int64_t)y * y >> 28;
    if (xx + yy > (4LL << 28)) return n;
    y = (int32_t)((int64_t)x * y >> 27) + cy;
    x = (int32_t)(xx - yy) + cx;
  }
  return «TUR¦ROUNDS»;
}

// «Bütün resmi hesaplar; istenirse yazar. Dönen: toplam tur sayısı¦Computes the whole picture and prints it if asked. Returns the total number of rounds»
template <typename T> uint32_t «resim¦picture»(bool «yaz¦print») {
  const double «adim¦step» = «GENISLIK¦SPAN» / «SUTUN¦COLS»;
  uint32_t «toplam¦total» = 0;
  for (int r = 0; r < «SATIR¦ROWS»; r++) {
    for (int c = 0; c < «SUTUN¦COLS»; c++) {
      // «Monitörde bir harf, eninin iki katı boydadır.¦A letter in the monitor is twice as high as it is wide.»
      int n = «kac¦escape»<T>(«ORTA_X¦MID_X» + (c - «SUTUN¦COLS» / 2) * «adim¦step», (r - «SATIR¦ROWS» / 2) * «adim¦step» * 2);
      «toplam¦total» += n;
      if («yaz¦print») Serial.print(n == «TUR¦ROUNDS» ? '#' : " .:-=+*"[min(n / 3, 6)]);
    }
    if («yaz¦print») Serial.println();
  }
  return «toplam¦total»;
}

template <typename T> void «yaris¦race»(const char *«ad¦name») {
  uint32_t t = micros(), n = «resim¦picture»<T>(false);
  t = micros() - t;
  Serial.printf("%-8s %8.1f ms  %6.1f ns/%s  (%lu %s)\n", «ad¦name», t / 1000.0, t * 1000.0 / n, "«tur¦round»", (unsigned long)n, "«tur¦rounds»");
}

void setup() {
  Serial.begin(115200);
  delay(2000);
  «resim¦picture»<float>(true);
}

void loop() {
#if defined(__riscv)
  const char *«cekirdek¦core» = "RP2350 RISC-V";
#elif defined(PICO_RP2350)
  const char *«cekirdek¦core» = "RP2350 Arm";
#else
  const char *«cekirdek¦core» = "RP2040";
#endif
  Serial.printf("\n%s, %d MHz\n", «cekirdek¦core», rp2040.f_cpu() / 1000000);
  «yaris¦race»<float>("float");
  «yaris¦race»<double>("double");
  «yaris¦race»<int32_t>("«tam sayi¦integer»");
  delay(10000);
}
