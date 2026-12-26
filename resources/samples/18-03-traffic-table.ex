name: «Tabloyla_Trafik_Isigi¦Traffic_Light_Table»
title: «Trafik ışığı: davranış bir tabloda¦Traffic light: the behaviour is a table»
cat: python
lang: python
boards: pico
parts: «Kırmızı, sarı, yeşil LED, 3 adet 220 Ω direnç, düğme¦Red, yellow and green LED, 3 resistors of 220 Ω, button»
wiring: «GP18, GP19, GP20 → direnç → kırmızı, sarı, yeşil → GND. GP14 → düğme → GND¦GP18, GP19, GP20 → resistor → red, yellow, green → GND. GP14 → button → GND»
about: «Bir sözlük her durum için hangi ışıkların yandığını, süreyi ve sıradaki durumu tutar. Döngü yalnız bu tabloyu okur; ışığın davranışını değiştirmek için koda değil tabloya dokunursun.¦A dictionary holds for every state which lamps are on, for how long, and what comes next. The loop only reads this table; to change the behaviour you touch the table, not the code.»
try: «Tabloya gece durumu ekle: yalnız sarı 500 ms yansın, sonra hiçbir ışığı yanmayan yarım saniyelik ikinci bir durum gelsin ve bunlar birbirini göstersin. Program gece durumunda başlasın diye durum = "kirmizi" satırına onun adını yaz.¦Add a night mode to the table: a state with only yellow for 500 ms, then a second one of half a second with no lamp, each naming the other as next. To start in night mode, put its name into the line state = "red".»
---
import time
from machine import Pin

«ISIKLAR¦LAMPS» = [Pin(n, Pin.OUT) for n in (18, 19, 20)]  # «Kırmızı, sarı, yeşil¦Red, yellow, green»
«DUGME¦BUTTON» = Pin(14, Pin.IN, Pin.PULL_UP)

# «durum: (yanan ışıklar, milisaniye, sıradaki durum)¦state: (lamps that are on, milliseconds, next state)»
«TABLO¦TABLE» = {
    "«kirmizi¦red»": ((1, 0, 0), 4000, "«hazir¦ready»"),
    "«hazir¦ready»": ((1, 1, 0), 1000, "«yesil¦green»"),
    "«yesil¦green»": ((0, 0, 1), 5000, "«sari¦yellow»"),
    "«sari¦yellow»": ((0, 1, 0), 1500, "«kirmizi¦red»"),
}


def «goster¦show»(«durum¦state»):
    for «isik¦lamp», «acik¦on» in zip(«ISIKLAR¦LAMPS», «TABLO¦TABLE»[«durum¦state»][0]):
        «isik¦lamp».value(«acik¦on»)
    print(«durum¦state»)


«durum¦state» = "«kirmizi¦red»"
«yaya¦walker» = False
«goster¦show»(«durum¦state»)
«giris¦entered» = time.ticks_ms()

while True:
    _, «sure¦length», «sonraki¦following» = «TABLO¦TABLE»[«durum¦state»]
    if «DUGME¦BUTTON».value() == 0 and not «yaya¦walker»:
        «yaya¦walker» = True
        print("«yaya bekliyor¦somebody wants to cross»")
    if «yaya¦walker» and «durum¦state» == "«yesil¦green»":
        «sure¦length» = 1500  # «Bekleyen varsa yeşil kısalır.¦Green gets shorter when somebody waits.»
    if time.ticks_diff(time.ticks_ms(), «giris¦entered») >= «sure¦length»:
        «durum¦state» = «sonraki¦following»
        «giris¦entered» = time.ticks_ms()
        «goster¦show»(«durum¦state»)
        if «durum¦state» == "«kirmizi¦red»":
            «yaya¦walker» = False
    time.sleep_ms(10)
