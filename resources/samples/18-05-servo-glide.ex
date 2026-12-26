name: «Yumusak_Servo¦Smooth_Servo»
title: «Servo: yavaş başla, yavaş dur¦Servo: start slowly, stop slowly»
cat: python
lang: python
boards: pico
parts: «SG90 servo¦SG90 servo»
wiring: «Servo: turuncu → GP17, kırmızı → VBUS (USB'nin 5 V'u), kahverengi → GND¦Servo: orange → GP17, red → VBUS (the 5 V of the USB), brown → GND»
about: «Servo, saniyede 50 kez gelen darbenin uzunluğuna göre döner: 1 ms bir uç, 2 ms öbür uç. Ara konumları bir üreteç işlev tek tek verir (yield); bir liste hazırlanmaz, bu yüzden pek bellek harcanmaz.¦A servo turns according to the length of a pulse that comes 50 times a second: 1 ms is one end, 2 ms the other. A generator function hands out the positions in between one at a time (yield); no list is made, so it takes hardly any memory.»
try: «Birçok servo daha geniş döner: KISA değerini 600, UZUN değerini 2400 yap. Uçta vızıldıyorsa sınıra dayanmıştır, değeri geri çek. Birden çok servoya ayrı 5 V besleme ver ve GND'leri birleştir.¦Many servos turn farther: set SHORT to 600 and LONG to 2400. If it buzzes at the end it is pushing against its limit, so go back a little. Give several servos a 5 V supply of their own and join the GNDs.»
---
import math
import time
from machine import PWM, Pin

«KISA¦SHORT», «UZUN¦LONG» = 1000, 2000  # «Mikrosaniye: iki ucun darbesi¦Microseconds: the pulses of the two ends»
servo = PWM(Pin(17), freq=50)


def «git¦go»(«yuzde¦percent»):
    us = «KISA¦SHORT» + («UZUN¦LONG» - «KISA¦SHORT») * «yuzde¦percent» / 100
    servo.duty_ns(int(us * 1000))


def «yol¦way»(a, b, «adim¦steps»=50):
    """«a'dan b'ye ara konumlar: başta ve sonda sık, ortada seyrek¦Positions from a to b: close together at both ends, wide in the middle»"""
    for i in range(«adim¦steps» + 1):
        yield a + (b - a) * (1 - math.cos(math.pi * i / «adim¦steps»)) / 2


«yer¦place» = 50
try:
    while True:
        for «hedef¦target» in (0, 100, 25, 75, 50):
            print("«hedef¦target»: %", «hedef¦target»)
            for «konum¦position» in «yol¦way»(«yer¦place», «hedef¦target»):
                «git¦go»(«konum¦position»)
                time.sleep_ms(20)  # «Servo da 20 ms'de bir darbe alır.¦The servo gets a pulse every 20 ms as well.»
            «yer¦place» = «hedef¦target»
            time.sleep_ms(300)
finally:
    servo.deinit()  # «Durdur'a basınca da çalışır: servo gevşer.¦Also runs when you press Stop: the servo lets go.»
