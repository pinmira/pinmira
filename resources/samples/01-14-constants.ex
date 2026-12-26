name: «Sabitler¦Constants»
title: «Sabitler: const, enum ve #define¦Constants: const, enum and #define»
cat: basics
about: «#define derlemeden önce metni olduğu gibi yerine koyar; türü yoktur ve şaşırtıcı sonuçlar verebilir. Tek bir değer için const, seçenek listesi için enum daha güvenlidir.¦#define pastes text before the program is built; it has no type and can give surprising results. For a single value const is safer, for a list of choices enum.»
try: «KARE tanımını ((x) * (x)) yap: ilk sonuç da 25 olur. Sonra loop içine BEKLE = 5; yaz: derleyici const bir değerin değişmesine izin vermez.¦Change SQUARE to ((x) * (x)) and the first result becomes 25 too. Then write PAUSE = 5; inside loop: the compiler does not let a const change.»
---
#define «KARE¦SQUARE»(x) x * x
constexpr long «kareAl¦squareOf»(long x) { return x * x; }  // «Sabit değerle çağrılınca sonucu derleyici hesaplar.¦With a constant value, the compiler works out the result.»

const int «BEKLE¦PAUSE» = 700;  // «Türü vardır, değiştirilemez, RAM'de yer tutmaz.¦Has a type, cannot change, takes no RAM.»

enum «Isik¦Light» { «KIRMIZI¦RED», «SARI¦YELLOW», «YESIL¦GREEN», «ISIK_SAYISI¦LIGHT_COUNT» };  // 0, 1, 2, 3
const char *const «AD¦NAME»[«ISIK_SAYISI¦LIGHT_COUNT»] = {"«kirmizi¦red»", "«sari¦yellow»", "«yesil¦green»"};

void setup() {
  Serial.begin(115200);
  Serial.print("#define:   ");
  Serial.println(«KARE¦SQUARE»(2 + 3));  // «2 + 3 * 2 + 3 olur.¦Becomes 2 + 3 * 2 + 3.»
  Serial.print("constexpr: ");
  Serial.println(«kareAl¦squareOf»(2 + 3));  // «Önce 5 hesaplanır, sonra karesi.¦5 is worked out first, then squared.»
}

void loop() {
  // «Listenin sonundaki ad, seçenek sayısını kendiliğinden verir.¦The last name in the list gives the number of choices by itself.»
  for (int i = 0; i < «ISIK_SAYISI¦LIGHT_COUNT»; i++) {
    Serial.print(i);
    Serial.print(" = ");
    Serial.println(«AD¦NAME»[i]);
    delay(«BEKLE¦PAUSE»);
  }
}
