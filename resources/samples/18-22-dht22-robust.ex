name: «Saglam_DHT22¦Robust_DHT22»
title: «DHT22: yanıt gelmezse de ayakta kal¦DHT22: keep going when it does not answer»
cat: python
lang: python
boards: pico
parts: «DHT22 (AM2302) algılayıcı, 10 kΩ direnç¦DHT22 (AM2302) sensor, 10 kΩ resistor»
wiring: «Bacak 1 → 3V3(OUT), bacak 2 → GP19, bacak 4 → GND, bacak 3 boş. Direnç bacak 1 ile 2 arasında; modül kartlarında bu direnç hazır olur.¦Leg 1 → 3V3(OUT), leg 2 → GP19, leg 4 → GND, leg 3 stays free. Resistor between legs 1 and 2; module boards already have it.»
about: «Sürücü MicroPython'un içindedir. Algılayıcılar arada bir yanıt vermez ya da bozuk veri yollar; program bunu yakalar, birkaç kez dener ve son sağlam ölçümün ne kadar eski olduğunu yazar. Eski bir değeri yeni gibi göstermez.¦The driver is part of MicroPython. Sensors sometimes do not answer or send damaged data; the program catches that, tries a few times and shows how old the last good reading is. It never passes an old value off as a new one.»
try: «Çalışırken veri kablosunu çek: ölçüm yaşlanır ve 20 saniye sonra geçersiz sayılır. Kabloyu tak; program kaldığı yerden sürer. Simülatörde algılayıcı olmadığı için yalnız “yanıt yok” görürsün.¦Pull out the data wire while it runs: the reading gets older and stops counting after 20 seconds. Plug it in again and the program carries on. The simulator has no sensor, so there you only see "no answer".»
---
import time
from dht import DHT22
from machine import Pin

«algilayici¦sensor» = DHT22(Pin(19))
«ESKI¦TOO_OLD» = 20  # «Saniye¦Seconds»


def «olc¦measure»(«deneme¦tries»=3):
    """«(sıcaklık, nem) ya da None¦(temperature, humidity) or None»"""
    for n in range(«deneme¦tries»):
        if n:
            time.sleep(2)  # «DHT22 iki saniyede bir ölçebilir.¦A DHT22 can measure once every two seconds.»
        try:
            «algilayici¦sensor».measure()
            return «algilayici¦sensor».temperature(), «algilayici¦sensor».humidity()
        except OSError:
            print("«  yanit yok: kabloya ve besleme ucuna bak¦  no answer: check the wire and the supply»")
        except Exception as «hata¦error»:  # «Sürücü, veri bozuksa Exception("checksum error") verir.¦The driver raises Exception("checksum error") for damaged data.»
            print(" ", «hata¦error»)
    return None


«son¦latest», «son_an¦latest_at» = None, 0
while True:
    «yeni¦fresh» = «olc¦measure»()
    if «yeni¦fresh»:
        «son¦latest», «son_an¦latest_at» = «yeni¦fresh», time.ticks_ms()
    «yas¦age» = time.ticks_diff(time.ticks_ms(), «son_an¦latest_at») // 1000
    if «yas¦age» >= «ESKI¦TOO_OLD»:
        «son¦latest» = None  # «Unutulur; sayaç günler sonra başa dönünce yeni sanılmasın.¦Forgotten, so that it cannot pass as new when the counter turns over days later.»
    if «son¦latest»:
        print(f"{«son¦latest»[0]:.1f} C  % {«son¦latest»[1]:.0f} «nem¦humidity»  ({«yas¦age»} s «once¦ago»)")
    else:
        print("«Gecerli olcum yok¦No valid reading»")
    time.sleep(2)
