name: «Teensy_Ukulele¦Teensy_Ukulele»
title: «Teensy: Kendi çalan ukulele (ses kütüphanesi)¦Teensy: A ukulele that plays itself (Audio library)»
cat: families
boards: teensy
parts: «Yükselteçli hoparlör, 1 kΩ direnç, 1 µF kondansatör¦Speaker with amplifier, 1 kΩ resistor, 1 µF capacitor»
wiring: «Teensy 4.x: pin 12 → 1 kΩ → 1 µF → yükselteç girişi. Teensy 3.2: A14, Teensy 3.5 ve 3.6: A21 aynı biçimde. GND → yükselteç GND'si¦Teensy 4.x: pin 12 → 1 kΩ → 1 µF → input of the amplifier. Teensy 3.2: A14, Teensy 3.5 and 3.6: A21 in the same way. GND → GND of the amplifier»
about: «Teensy'nin ses kütüphanesi, birbirine kabloyla bağlanır gibi bağlanan ses parçalarından oluşur ve saniyede 44.100 örneği arka planda üretir. Buradaki dört parça gerilmiş teli taklit eder (Karplus-Strong): kısa bir gürültü, telin boyu kadar geciktirilip her turda biraz yumuşatılır. Program yalnız akoru seçer ve tellere vurur.¦The Audio library of the Teensy consists of sound blocks that you join as if with wires, and it makes 44,100 samples a second in the background. Four blocks here imitate a stretched string (Karplus-Strong): a short burst of noise is delayed by the length of the string and smoothed a little in every round. The program only picks the chord and strums.»
try: «SARKI dizisine kendi akorlarını yaz. VURUS_ARASI değerini 80 yap: teller tek tek duyulur. Monitör, ses için işlemcinin yüzde kaçının harcandığını gösterir.¦Write your own chords into SONG. Set STRUM_GAP to 80 to hear the strings one by one. The monitor shows how much of the processor the sound takes.»
---
#include <Audio.h>

AudioSynthKarplusStrong «tel¦strings»[4];
AudioMixer4 «karistirici¦mixer»;
#if defined(__IMXRT1062__)  // «Teensy 4.x: pin 10 ve 12¦Teensy 4.x: pins 10 and 12»
AudioOutputMQS «cikis¦output»;
AudioConnection «sol¦left»(«karistirici¦mixer», 0, «cikis¦output», 0), «sag¦right»(«karistirici¦mixer», 0, «cikis¦output», 1);
#elif defined(__MK20DX256__) || defined(__MK64FX512__) || defined(__MK66FX1M0__)  // «Teensy 3.2, 3.5, 3.6: gerçek analog çıkış (DAC)¦Teensy 3.2, 3.5, 3.6: a true analog output (DAC)»
AudioOutputAnalog «cikis¦output»;
AudioConnection «sol¦left»(«karistirici¦mixer», 0, «cikis¦output», 0);
#else
#error «Bu ornek Teensy 3.2, 3.5, 3.6 ve 4.x icindir.¦This example is for Teensy 3.2, 3.5, 3.6 and 4.x.»
#endif
AudioConnection k0(«tel¦strings»[0], 0, «karistirici¦mixer», 0), k1(«tel¦strings»[1], 0, «karistirici¦mixer», 1);
AudioConnection k2(«tel¦strings»[2], 0, «karistirici¦mixer», 2), k3(«tel¦strings»[3], 0, «karistirici¦mixer», 3);

const float «BOS_TEL¦OPEN»[4] = {392.00, 261.63, 329.63, 440.00};  // «Sol, do, mi, la (Hz)¦G, C, E, A (Hz)»
struct «Akor¦Chord» {
  const char *«ad¦name»;
  uint8_t «perde¦fret»[4];  // «Her telde kaçıncı perde? Bir perde yarım sestir.¦Which fret on each string? One fret is a semitone.»
};
const «Akor¦Chord» «SARKI¦SONG»[] = {{"C", {0, 0, 0, 3}}, {"Am", {2, 0, 0, 0}}, {"F", {2, 0, 1, 0}}, {"G", {0, 2, 3, 2}}};
const int «VURUS_ARASI¦STRUM_GAP» = 18;  // «Teller arası, ms¦Between two strings, ms»

void «vur¦strum»(const «Akor¦Chord» &a, bool «asagi¦down», float «guc¦force») {
  for (int i = 0; i < 4; i++) {
    int t = «asagi¦down» ? i : 3 - i;
    «tel¦strings»[t].noteOn(«BOS_TEL¦OPEN»[t] * powf(2, a.«perde¦fret»[t] / 12.0f), «guc¦force»);
    delay(«VURUS_ARASI¦STRUM_GAP»);
  }
}

void setup() {
  Serial.begin(115200);
  AudioMemory(16);  // «Parçalar arasında gidip gelen örnek paketleri¦Packets of samples that travel between the blocks»
  for (int i = 0; i < 4; i++) «karistirici¦mixer».gain(i, 0.25);  // «Dört telin toplamı taşmasın.¦The sum of four strings must not overflow.»
}

void loop() {
  for (const «Akor¦Chord» &a : «SARKI¦SONG») {
    // «Aşağı, aşağı, yukarı, aşağı¦Down, down, up, down»
    «vur¦strum»(a, true, 0.9);
    delay(500);
    «vur¦strum»(a, true, 0.6);
    delay(250);
    «vur¦strum»(a, false, 0.5);
    delay(250);
    «vur¦strum»(a, true, 0.7);
    delay(500);
    Serial.print(a.«ad¦name»);
    Serial.print("  «islemci¦processor» (%): ");
    Serial.println(AudioProcessorUsageMax(), 2);
    AudioProcessorUsageMaxReset();
  }
}
