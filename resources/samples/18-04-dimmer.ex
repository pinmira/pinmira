name: «Pico_Isik_Ayari¦Pico_Dimmer»
title: «Potansiyometreyle ışık ayarı¦Dim a light with a knob»
cat: python
lang: python
boards: pico
parts: «Potansiyometre, LED, 220 Ω direnç¦Potentiometer, LED, 220 Ω resistor»
wiring: «Potansiyometrenin ortası → GP26, iki ucu → 3V3(OUT) ve GND. GP15 → direnç → LED → GND¦Middle of the potentiometer → GP26, its ends → 3V3(OUT) and GND. GP15 → resistor → LED → GND»
about: «Ölçüm de parlaklık da 0 ile 65535 arasındadır, bu yüzden aralık çevirmek gerekmez. Ölçüm önce yumuşatılır, sonra karesi alınır; göz karanlıkta küçük farkları daha çok gördüğü için ayar böyle eşit adımlı hissedilir.¦Reading and brightness both run from 0 to 65535, so no range has to be converted. The reading is smoothed first and then squared; the eye sees small differences better in the dark, and this way the knob feels even.»
try: «Grafik görünümünü aç ve düğmeyi çevir: iki çizgi yalnız uçlarda buluşur. Sonra kare satırını isik = yumusak yap ve ilk çeyrekte farkı gör.¦Open the plotter and turn the knob: the two lines meet only at the ends. Then make the squaring line light = smooth and see the difference in the first quarter.»
---
import time
from machine import ADC, PWM, Pin

«EN_COK¦TOP» = 65535
«dugme¦knob» = ADC(26)
led = PWM(Pin(15), freq=1000, duty_u16=0)  # «Saniyede 1000 kez açılıp kapanır; göz bunu sabit ışık görür.¦On and off 1000 times a second; the eye sees a steady light.»
«yumusak¦smooth» = «dugme¦knob».read_u16()

while True:
    for _ in range(10):
        # «Her ölçümde farkın yalnız dörtte biri alınır; titreme böyle söner.¦Each reading moves it by only a quarter of the difference; that removes the jitter.»
        «yumusak¦smooth» += («dugme¦knob».read_u16() - «yumusak¦smooth») // 4
        # «65535 x 65535, C++'ta 32 bitlik int'e sığmaz. Python sayıları gerektiği kadar büyür.¦65535 x 65535 does not fit a 32-bit int in C++. Python numbers grow as needed.»
        «isik¦light» = «yumusak¦smooth» * «yumusak¦smooth» // «EN_COK¦TOP»
        led.duty_u16(«isik¦light»)
        time.sleep_ms(10)
    print(f"«dugme¦knob»:{«yumusak¦smooth» * 100 // «EN_COK¦TOP»} «isik¦light»:{«isik¦light» * 100 // «EN_COK¦TOP»}")
