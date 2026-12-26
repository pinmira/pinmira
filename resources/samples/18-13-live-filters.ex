name: «Canli_Suzgecler¦Live_Filters»
title: «Canlı grafik: ortalama ve ortanca¦Live plot: mean and median»
cat: python
lang: python
boards: pico
parts: «Potansiyometre¦Potentiometer»
wiring: «Potansiyometrenin ortası → GP26, iki ucu → 3V3(OUT) ve GND¦Middle of the potentiometer → GP26, its ends → 3V3(OUT) and GND»
about: «Son ölçümler küçük bir pencerede durur; sum ve sorted ile iki süzgeç birer satıra sığar. Program arada bir bilerek yanlış ölçüm ekler: ortalama bununla sıçrar, ortanca ise aldırmaz. Her satırdaki ad:değer çiftlerini Grafik görünümü kendisi çizer.¦The latest readings are kept in a small window; with sum and sorted each of the two filters fits on one line. The program slips in a wrong reading now and then: the mean jumps, the median does not care. The plotter draws the name:value pairs of each line by itself.»
try: «Grafik görünümünü aç ve düğmeyi hızlı çevir: iki süzgeç de geriden gelir. Pencereyi 21 yap: çizgiler düzelir ama gecikme de büyür.¦Open the plotter and turn the knob quickly: both filters lag behind. Make the window 21 long: the lines get smoother, but the lag grows too.»
---
import random
import time
from machine import ADC


class «Pencere¦Window»:
    """«Son n değeri tutar¦Keeps the latest n values»"""

    def __init__(self, n, «ilk¦first»):
        self.«degerler¦values» = [«ilk¦first»] * n
        self.«yer¦at» = 0

    def «ekle¦add»(self, x):
        self.«degerler¦values»[self.«yer¦at»] = x  # «En eskinin yerine yazılır.¦Replaces the oldest one.»
        self.«yer¦at» = (self.«yer¦at» + 1) % len(self.«degerler¦values»)

    def «ortalama¦mean»(self):
        return sum(self.«degerler¦values») / len(self.«degerler¦values»)

    def «ortanca¦median»(self):
        return sorted(self.«degerler¦values»)[len(self.«degerler¦values») // 2]


adc = ADC(26)


def «yuzde¦percent»():
    return adc.read_u16() * 100 / 65535


def «olc¦measure»():
    if random.random() < 0.05:  # «Yirmide bir: sahte sıçrama¦One in twenty: a false spike»
        return random.choice((0, 100))
    return «yuzde¦percent»()


«pencere¦window» = «Pencere¦Window»(7, «yuzde¦percent»())  # «Tek sayı olsun ki ortada bir değer dursun.¦An odd number, so that there is one in the middle.»
while True:
    x = «olc¦measure»()
    «pencere¦window».«ekle¦add»(x)
    print(f"«ham¦raw»:{x:.1f} «ortalama¦mean»:{«pencere¦window».«ortalama¦mean»():.1f} «ortanca¦median»:{«pencere¦window».«ortanca¦median»():.1f}")
    time.sleep_ms(50)
