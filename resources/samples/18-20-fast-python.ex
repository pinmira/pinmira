name: «Hizli_Python¦Fast_Python»
title: «Aynı işi dört hızda yap¦One job at four speeds»
cat: python
lang: python
boards: pico
about: «Dört bin baytın XOR toplamını dört yolla hesaplar ve süreleri karşılaştırır. native, işlevi makine koduna çevirir. viper ayrıca sayıları 32 bitlik, veriyi de çıplak bir bellek adresi sayar; hız oradan gelir ama taşma ve sınır denetimi ortadan kalkar.¦Computes the XOR of four thousand bytes in four ways and compares the times. native turns the function into machine code. viper also treats numbers as 32 bits wide and the data as a bare memory address; that is where the speed comes from, but the checks for overflow and limits are gone.»
try: «VERI uzunluğunu iki katına çıkar: süreler iki katına çıkar, oranlar aynı kalır. viper içinde veriden uzun okuma: sınır denetimi yoktur, başka belleği okursun.¦Make DATA twice as long: the times double, the ratios stay. Never read past the end of the data in viper: nothing checks it, and you would read foreign memory.»
---
import time
import micropython

«VERI¦DATA» = bytes(i * 7 & 255 for i in range(4000))


def «sirayla¦by_index»(«veri¦data»):
    x = 0
    for i in range(len(«veri¦data»)):
        x ^= «veri¦data»[i]
    return x


def «dogrudan¦by_item»(«veri¦data»):
    x = 0
    for b in «veri¦data»:  # «Sıra numarasıyla uğraşmaz, bu yüzden hızlıdır.¦Has no index to look after, so it is faster.»
        x ^= b
    return x


@micropython.native
def «makine_kodu¦native_code»(«veri¦data»):
    x = 0
    for b in «veri¦data»:
        x ^= b
    return x


@micropython.viper
def «viper_ile¦with_viper»(«veri¦data») -> int:
    p = ptr8(«veri¦data»)  # «Verinin bellekteki adresi, bayt bayt¦Address of the data in memory, byte by byte»
    n = int(len(«veri¦data»))
    x = 0
    for i in range(n):
        x ^= p[i]
    return x


«YOLLAR¦WAYS» = (
    ("«sirayla¦by index»", «sirayla¦by_index»),
    ("«dogrudan¦by item»", «dogrudan¦by_item»),
    ("native", «makine_kodu¦native_code»),
    ("viper", «viper_ile¦with_viper»),
)
«ilk¦first» = 0
for «ad¦name», «islev¦function» in «YOLLAR¦WAYS»:
    «bas¦start» = time.ticks_us()
    «sonuc¦result» = «islev¦function»(«VERI¦DATA»)
    us = time.ticks_diff(time.ticks_us(), «bas¦start»)
    «ilk¦first» = «ilk¦first» or us  # «İlk yolun süresi ölçü alınır.¦The time of the first way is the yardstick.»
    print(f"{«ad¦name»:9} «sonuc¦result» {«sonuc¦result»:3}  {us:6} us  {«ilk¦first» / us:5.1f} «kat hizli¦times as fast»")
