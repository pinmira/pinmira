name: «Dort_Tuslu_Piyano¦Four_Key_Piano»
title: «Dört düğmeli piyano¦Piano with four buttons»
cat: digital
boards: avr
parts: «4 düğme, pasif buzzer, 220 Ω direnç¦4 push buttons, passive buzzer, 220 Ω resistor»
wiring: «Pin 2, 3, 4, 5 → birer düğme → GND. Pin 8 → 220 Ω direnç → buzzer → GND. Düğme yerine kuvvet algılayıcısı (FSR) da olur: 5V → FSR → A0 ... A3, her birinden 10 kΩ → GND¦Pins 2, 3, 4, 5 → one button each → GND. Pin 8 → 220 Ω resistor → buzzer → GND. Force sensors (FSR) can take the place of the buttons: 5V → FSR → A0 ... A3, and 10 kΩ from each of these to GND»
about: «Ses yalnız basılan tuş değişince başlatılır ya da durdurulur. Her turda yeniden tone() çağırmak dalgayı baştan başlatır ve ses cızırdar.¦The sound is only started or stopped when the pressed key changes. Calling tone() again in every round would restart the wave and make it crackle.»
try: «NOTA dizisini {440, 523, 587, 659} yap: la, do, re ve mi ile bambaşka ezgiler çıkar.¦Change NOTE to {440, 523, 587, 659}: with A, C, D and E you can play quite different tunes.»
---
const int BUZZER = 8;
const int «TUS¦KEY»[] = {2, 3, 4, 5};
const bool «KUVVET¦FORCE» = false;  // «true: düğme yerine kuvvet algılayıcısı¦true: force sensors instead of buttons»
const int «NOTA¦NOTE»[] = {262, 330, 392, 523};  // «do, mi, sol, ince do (Hz)¦C, E, G, high C (Hz)»

// «Kuvvet algılayıcısı açık kapalı değildir: bastıkça direnci düşer, gerilim yükselir. Tuş saymak için bir eşik seçilir.¦A force sensor is not just on or off: the harder you press, the lower its resistance and the higher the voltage. A limit decides when it counts as a key.»
bool «basili¦pressed»(int i) {
  return «KUVVET¦FORCE» ? analogRead(A0 + i) > 300 : digitalRead(«TUS¦KEY»[i]) == LOW;
}

void setup() {
  Serial.begin(115200);
  for (int p : «TUS¦KEY») pinMode(p, INPUT_PULLUP);
  pinMode(BUZZER, OUTPUT);
}

void loop() {
  static int «calan¦playing» = 0;
  int «istenen¦wanted» = 0;  // «0: sessiz¦0: silence»
  for (int i = 0; i < 4; i++) {
    if («basili¦pressed»(i)) «istenen¦wanted» = «NOTA¦NOTE»[i];  // «İkisi basılıysa ince olan çalar.¦If two are pressed, the higher one plays.»
  }
  if («istenen¦wanted» != «calan¦playing») {
    «calan¦playing» = «istenen¦wanted»;
    if («calan¦playing» > 0) tone(BUZZER, «calan¦playing»);
    else noTone(BUZZER);
    Serial.println(«calan¦playing»);
  }
  delay(10);  // «Temas titremesini de yutar.¦Hides contact bounce as well.»
}
