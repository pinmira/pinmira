name: «Tablo_Kaydi¦Table_Log»
title: «Excel'e uygun kayıt¦Log for a spreadsheet»
cat: serial
boards: avr,esp32,pico
about: «Zaman ve ölçümleri virgülle ayırarak yazar. Monitördeki “Dosyaya yaz” ile kaydedip tablo programında açabilirsin.¦Writes time and measurements separated by commas. Save them with “Log to file” in the monitor and open them in a spreadsheet.»
try: «Monitörde “Dosyaya yaz” düğmesine bas, bir dakika bekle ve kaydı aç.¦Press “Log to file” in the monitor, wait a minute and open the file.»
---
const unsigned long «ARALIK¦INTERVAL» = 1000;
unsigned long «sonraki¦next» = 0;

void setup() {
  Serial.begin(115200);
  Serial.println("ms,A0,A3,volt0");
}

void loop() {
  if ((long)(millis() - «sonraki¦next») < 0) return;
  «sonraki¦next» += «ARALIK¦INTERVAL»;  // «Kayma birikmez: her ölçüm tam bir saniye sonra.¦No drift: every measurement is exactly one second later.»
  int a = analogRead(A0), b = analogRead(A3);
  Serial.print(millis());
  Serial.print(',');
  Serial.print(a);
  Serial.print(',');
  Serial.print(b);
  Serial.print(',');
  Serial.println(a * 5.0 / 1023, 3);
}
