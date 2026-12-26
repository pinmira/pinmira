name: «Adresi_Parcala¦Take_Address_Apart»
title: «Bir web adresini parçalarına ayır (metin komutları)¦Take a web address apart (text commands)»
cat: serial
about: «Kartın aldığı komutlar çoğu zaman tek parça yazıdır: içinden ad, sayı ve seçenek çıkarmak gerekir. Bir web adresi bunun en iyi alıştırmasıdır. indexOf() aranan işaretin yerini söyler, bulamazsa -1 döner; her parçadan sonra kalan yazı kısaltılır ve iş kolaylaşır.¦Commands often reach a board as one piece of text, and you have to get names, numbers and options out of it. A web address is the best exercise for that. indexOf() tells where a sign stands and returns -1 if there is none; after every step the rest of the text is cut shorter and the job gets easier.»
try: «Monitörden kendi adresini gönder, örneğin https://ornek.com/kapi?ac=evet&not=iyi%20geceler. Sonra “?”i olmayan, “:”si olmayan ve boş adresler dene: program hiçbirinde şaşırmamalı.¦Send an address of your own from the monitor, such as https://example.com/door?open=yes&note=good%20night. Then try addresses without “?”, without “:” and an empty one: none of them may confuse the program.»
---
void «yaz¦print»(const char *«ad¦name», const String &«deger¦value») {
  Serial.print(«ad¦name»);
  for (size_t i = strlen(«ad¦name»); i < 8; i++) Serial.print(' ');  // «Alt alta hizala.¦Line them up.»
  Serial.println(«deger¦value»);
}

// «%20 boşluk, %C3%BC ü harfidir: adreste yazılamayan her bayt iki basamakla yazılır. + yalnız seçeneklerde boşluktur, yolda artı işaretidir.¦%20 is a space, %C3%BC is ü: every byte that must not stand in an address is written with two digits. A + is a space in the options only; in the path it is a plus.»
String «coz¦decode»(const String &s, bool «artiBosluk¦plusIsSpace») {
  String «sonuc¦result»;
  for (unsigned int i = 0; i < s.length(); i++) {
    if (s.charAt(i) == '+' && «artiBosluk¦plusIsSpace») {
      «sonuc¦result» += ' ';
    } else if (s.charAt(i) == '%' && i + 2 < s.length()) {
      «sonuc¦result» += (char)strtol(s.substring(i + 1, i + 3).c_str(), nullptr, 16);
      i += 2;
    } else {
      «sonuc¦result» += s.charAt(i);
    }
  }
  return «sonuc¦result»;
}

void «secenekler¦options»(String s) {  // «renk=mavi&guc=80¦colour=blue&power=80»
  while (s.length() > 0) {
    int «son¦end» = s.indexOf('&');
    if («son¦end» < 0) «son¦end» = s.length();
    String «cift¦pair» = s.substring(0, «son¦end»);
    s.remove(0, «son¦end» + 1);  // «İşlenen parçayı at, kalanla devam et.¦Drop the part that is done and go on with the rest.»
    int «esit¦equals» = «cift¦pair».indexOf('=');
    if («esit¦equals» < 0) «esit¦equals» = «cift¦pair».length();  // «“ac” gibi değersiz seçenek¦An option without a value, such as “open”»
    Serial.print("  ");
    Serial.print(«coz¦decode»(«cift¦pair».substring(0, «esit¦equals»), true));
    Serial.print(" = ");
    Serial.println(«coz¦decode»(«cift¦pair».substring(«esit¦equals» + 1), true));
  }
}

void «parcala¦takeApart»(String s) {
  Serial.println();
  s.trim();
  «yaz¦print»("«adres¦address»", s);

  String «kucuk¦lower» = s;
  «kucuk¦lower».toLowerCase();  // «HTTP:// ile http:// aynıdır.¦HTTP:// and http:// mean the same.»
  bool «guvenli¦secure» = «kucuk¦lower».startsWith("https://");
  if (!«guvenli¦secure» && !«kucuk¦lower».startsWith("http://")) {
    Serial.println("«http:// ya da https:// ile baslamali¦must start with http:// or https://»");
    return;
  }
  s.remove(0, «guvenli¦secure» ? 8 : 7);

  int «diyez¦hash» = s.indexOf('#');
  if («diyez¦hash» >= 0) s.remove(«diyez¦hash»);  // «#... yalnız tarayıcı içindir, sunucuya gitmez.¦#... is for the browser only and never goes to the server.»

  int «soru¦question» = s.indexOf('?');
  String «secenek¦query» = «soru¦question» < 0 ? String() : s.substring(«soru¦question» + 1);
  if («soru¦question» >= 0) s.remove(«soru¦question»);

  int «egik¦slash» = s.indexOf('/');
  String «yol¦path» = «egik¦slash» < 0 ? String("/") : s.substring(«egik¦slash»);
  if («egik¦slash» >= 0) s.remove(«egik¦slash»);

  long «kapi¦port» = «guvenli¦secure» ? 443 : 80;  // «long: Uno'nun int'i 32767'de biter, kapılar 65535'e kadar gider.¦long: the int of an Uno ends at 32767, ports go up to 65535.»
  int «ikiNokta¦colon» = s.lastIndexOf(':');
  if («ikiNokta¦colon» >= 0) {
    «kapi¦port» = s.substring(«ikiNokta¦colon» + 1).toInt();  // «Sayı değilse 0 çıkar.¦Gives 0 if it is not a number.»
    s.remove(«ikiNokta¦colon»);
  }
  if (s.length() == 0 || «kapi¦port» <= 0 || «kapi¦port» > 65535) {
    Serial.println("«sunucu adi ya da kapi eksik ya da yanlis¦server name or port missing or wrong»");
    return;
  }

  «yaz¦print»("«sunucu¦server»", s);
  «yaz¦print»("«kapi¦port»", String(«kapi¦port»));
  «yaz¦print»("«yol¦path»", «coz¦decode»(«yol¦path», false));
  String «dosya¦file» = «yol¦path».substring(«yol¦path».lastIndexOf('/') + 1);
  if («dosya¦file».endsWith(".html") || «dosya¦file».endsWith(".json")) «yaz¦print»("«dosya¦file»", «dosya¦file»);
  «secenekler¦options»(«secenek¦query»);
}

void setup() {
  Serial.begin(115200);
  Serial.setTimeout(200);
  «parcala¦takeApart»("http://192.168.1.50:8080/«lamba/salon?renk=mavi&guc=80¦lamp/hall?colour=blue&power=80»");
  «parcala¦takeApart»("HTTPS://«ornek.com/hava.json?sehir=Bal%C4%B1kesir&kisa#son¦example.com/weather.json?town=St+Ives&short#end»");
  «parcala¦takeApart»("ftp://«ornek.com¦example.com»");
}

void loop() {
  if (Serial.available()) «parcala¦takeApart»(Serial.readStringUntil('\n'));
}
