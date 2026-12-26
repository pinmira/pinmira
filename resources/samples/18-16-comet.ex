name: «Kuyruklu_Yildiz¦Comet»
title: «Renkli şeritte kuyruklu yıldız (NeoPixel)¦Comet on a colour strip (NeoPixel)»
cat: python
lang: python
boards: pico
parts: «8 LED'li WS2812B şerit, 330 Ω direnç¦WS2812B strip with 8 LEDs, 330 Ω resistor»
wiring: «GP22 → 330 Ω → DIN. Şeridin + ucu → VBUS (USB'nin 5 V'u), - ucu → GND¦GP22 → 330 Ω → DIN. + of the strip → VBUS (the 5 V of the USB), - → GND»
about: «Sürücü MicroPython'un içindedir. Her adımda bütün LED'ler biraz söner, baştaki yeniden yanar: kuyruk kendiliğinden oluşur. np[i] bir rengi hem yazar hem de geri okur; renk üç sayıdır: kırmızı, yeşil, mavi.¦The driver is part of MicroPython. At every step all LEDs fade a little and the one in front lights up again, so the tail appears by itself. np[i] both writes a colour and reads it back; a colour is three numbers: red, green, blue.»
try: «SONME değerini 0.9 yap: kuyruk uzar. İlk LED'in rengi titriyorsa kabloyu kısalt: 5 V ile beslenen şerit 3,5 V'un üstünü bekler, Pico 3,3 V verir; uzun kabloda 74AHCT125 gibi bir seviye çevirici gerekir.¦Set FADE to 0.9 for a longer tail. If the first LED flickers, use a shorter wire: a strip supplied with 5 V expects more than 3.5 V and a Pico gives 3.3 V; a long wire needs a level shifter such as the 74AHCT125.»
---
import time
from machine import Pin
from neopixel import NeoPixel

N = 8
«SONME¦FADE» = 0.6  # «Her adımda kalan parlaklık¦Brightness that is left after each step»
np = NeoPixel(Pin(22), N)

# «Parlaklık düşük tutuldu: USB'nin verebileceğinin çok altında kalır.¦Kept dim on purpose, far below what the USB can supply.»
«RENKLER¦COLOURS» = ((60, 20, 0), (0, 40, 50), (45, 0, 45))


def «sondur¦fade»():
    for i in range(N):
        np[i] = tuple(int(«isik¦light» * «SONME¦FADE») for «isik¦light» in np[i])


def «ucus¦flight»(«renk¦colour»):
    «gidis_donus¦there_and_back» = list(range(N)) + list(range(N - 2, 0, -1))
    for «bas¦head» in «gidis_donus¦there_and_back»:
        «sondur¦fade»()
        np[«bas¦head»] = «renk¦colour»
        np.write()  # «Renkler ancak burada şeride gider.¦Only here do the colours go out to the strip.»
        time.sleep_ms(70)


try:
    while True:
        for «renk¦colour» in «RENKLER¦COLOURS»:
            «ucus¦flight»(«renk¦colour»)
finally:
    np.fill((0, 0, 0))  # «Durdurunca şerit yanık kalmasın.¦Do not leave the strip on when you press Stop.»
    np.write()
