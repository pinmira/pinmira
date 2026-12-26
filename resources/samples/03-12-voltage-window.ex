name: «Gerilim_Penceresi¦Voltage_Window»
title: «Gerilim penceresi alarmı¦Voltage window alarm»
cat: analog
boards: avr
parts: «Potansiyometre¦Potentiometer»
wiring: «Potansiyometrenin ortası → A0, uçları 5V ve GND. A0'a 5 V'tan fazlasını verme.¦Middle of the potentiometer → A0, ends to 5V and GND. Never put more than 5 V on A0.»
about: «Gerilim iki sınırın arasında kalmalıdır. Dışarı çıkınca yalnız “alarm” demek yetmez: program ne zaman başladığını, en kötü değeri ve ne kadar sürdüğünü yazar. Bir arızayı sonradan ancak bunlarla anlarsın.¦The voltage must stay between two limits. When it leaves them, just saying “alarm” is not enough: the program notes when it began, the worst value and how long it lasted. Only that lets you understand a fault later.»
try: «PAY değerini 0 yap ve gerilimi tam sınırda tut: tek bir olay yerine onlarca kısa olay yazılır.¦Set MARGIN to 0 and hold the voltage right at a limit: instead of one event you get dozens of short ones.»
---
const int «ALT¦LOW_LIMIT» = 1500, «UST¦HIGH_LIMIT» = 3500;  // mV
const int «PAY¦MARGIN» = 100;  // «mV. İçeri girmiş sayılması için sınırı bu kadar geçmeli.¦mV. It has to pass the limit by this much to count as back inside.»

enum «Bolge¦Zone» { «DUSUK¦TOO_LOW» = -1, «NORMAL¦INSIDE» = 0, «YUKSEK¦TOO_HIGH» = 1 };
int «bolge¦zone» = «NORMAL¦INSIDE»;
unsigned long «baslangic¦began» = 0;
int «enKotu¦worst» = 0;

int milivolt() {
  long t = 0;
  for (int i = 0; i < 8; i++) t += analogRead(A0);
  return t * 5000 / (8 * 1024L);
}

int «bolgeBul¦findZone»(int mv) {
  // «Dışarıdaysa geri dönüş sınırı biraz daha içeridedir.¦When outside, the way back in is a little further.»
  if (mv < «ALT¦LOW_LIMIT» + («bolge¦zone» == «DUSUK¦TOO_LOW» ? «PAY¦MARGIN» : 0)) return «DUSUK¦TOO_LOW»;
  if (mv > «UST¦HIGH_LIMIT» - («bolge¦zone» == «YUKSEK¦TOO_HIGH» ? «PAY¦MARGIN» : 0)) return «YUKSEK¦TOO_HIGH»;
  return «NORMAL¦INSIDE»;
}

void «olayYaz¦report»(unsigned long «simdi¦now») {
  Serial.print(«bolge¦zone» == «DUSUK¦TOO_LOW» ? "«DUSUK¦TOO LOW»" : "«YUKSEK¦TOO HIGH»");
  Serial.print("  «baslangic¦from» ");
  Serial.print(«baslangic¦began» / 1000.0, 1);
  Serial.print(" s, «sure¦for» ");
  Serial.print((«simdi¦now» - «baslangic¦began») / 1000.0, 1);
  Serial.print(" s, «en kotu¦worst» ");
  Serial.print(«enKotu¦worst»);
  Serial.println(" mV");
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
  Serial.println("«izleniyor¦watching»");
}

void loop() {
  int mv = milivolt(), «yeni¦next» = «bolgeBul¦findZone»(mv);
  unsigned long «simdi¦now» = millis();

  if («yeni¦next» != «bolge¦zone») {
    if («bolge¦zone» != «NORMAL¦INSIDE») «olayYaz¦report»(«simdi¦now»);  // «Biten olay¦The event that has ended»
    «bolge¦zone» = «yeni¦next»;
    «baslangic¦began» = «simdi¦now»;
    «enKotu¦worst» = mv;
  } else if («bolge¦zone» == «DUSUK¦TOO_LOW») {
    «enKotu¦worst» = min(«enKotu¦worst», mv);
  } else if («bolge¦zone» == «YUKSEK¦TOO_HIGH») {
    «enKotu¦worst» = max(«enKotu¦worst», mv);
  }
  digitalWrite(LED_BUILTIN, «bolge¦zone» != «NORMAL¦INSIDE»);
  delay(10);
}
