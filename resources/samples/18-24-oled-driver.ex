name: «Kendi_OLED_Surucun¦Your_Own_OLED_Driver»
title: «OLED ekran: sürücüsünü kendin yaz¦OLED display: write the driver yourself»
cat: python
lang: python
boards: pico
parts: «128×64 I2C OLED ekran (SSD1306), potansiyometre¦128×64 I2C OLED display (SSD1306), potentiometer»
wiring: «SDA → GP4, SCL → GP5, VCC → 3V3(OUT), GND → GND. Potansiyometrenin ortası → GP26, iki ucu → 3V3(OUT) ve GND¦SDA → GP4, SCL → GP5, VCC → 3V3(OUT), GND → GND. Middle of the potentiometer → GP26, its ends → 3V3(OUT) and GND»
about: «Yazı ve çizgi çizmeyi framebuf modülü bilir; sürücüye yalnız ekranı açmak ve bellekteki resmi göndermek kalır, 30 satır yeter. Ekran takılı değilse resim seri monitöre karakterlerle çizilir; böylece çizimini parça gelmeden deneyebilirsin.¦The framebuf module knows how to draw text and lines; the driver only has to switch the display on and send the picture from memory, and 30 lines are enough. Without a display the picture is drawn with characters in the serial monitor, so you can try your drawing before the part arrives.»
try: «ciz işlevine ekran.ellipse(80, 27, 4, 4, 1) satırını ekle: küçük bir daire çıkar. Kartta denemek için Karta yaz komutunu kullan; sürücü lib klasöründedir.¦Add screen.ellipse(80, 27, 4, 4, 1) to the function draw: you get a small circle. On a board use Write to board, because the driver is in the folder lib.»
---
import time
from machine import ADC, I2C, Pin
from oled import OLED

«dugme¦knob» = ADC(26)
i2c = I2C(0, sda=Pin(4), scl=Pin(5), freq=400_000)
«takili¦present» = OLED.«ADRES¦ADDRESS» in i2c.scan()
«ekran¦screen» = OLED(i2c if «takili¦present» else None)


def «ciz¦draw»(«yuzde¦percent», «saniye¦seconds»):
    «ekran¦screen».fill(0)
    «ekran¦screen».text("«Seviye¦Level»: %d%%" % «yuzde¦percent», 0, 0)
    «ekran¦screen».rect(0, 12, 102, 10, 1)
    «ekran¦screen».fill_rect(1, 13, «yuzde¦percent», 8, 1)
    «ekran¦screen».text("%d s" % «saniye¦seconds», 0, 24)


if not «takili¦present»:
    print("«0x3C adresinde ekran yok, resim buraya cizilecek.¦No display at 0x3C, the picture is drawn here.»")
while True:
    «ciz¦draw»(«dugme¦knob».read_u16() * 100 // 65535, time.ticks_ms() // 1000)
    if «takili¦present»:
        «ekran¦screen».«goster¦show»()
        time.sleep_ms(50)
    else:
        «ekran¦screen».«yazdir¦print_to_serial»(104, 32)
        time.sleep(2)
---lib/oled.py
"""«SSD1306 OLED ekran, 128x64, I2C¦SSD1306 OLED display, 128x64, I2C»"""
import framebuf

«ACILIS¦START_UP» = (
    0xAE,  # «ekran kapalı¦display off»
    0x20, 0x00,  # «baytlar soldan sağa, satır satır¦bytes from left to right, row by row»
    0xA8, 63,  # «64 satır¦64 lines»
    0xDA, 0x12,  # «satır bacaklarının dizilişi¦how the line pins are arranged»
    0xA1, 0xC8,  # «resmi 180 derece çevir¦turn the picture by 180 degrees»
    0x81, 0x7F,  # «kontrast, 0-255¦contrast, 0-255»
    0x8D, 0x14,  # «OLED'in yüksek gerilimini kendi üretsin¦make the high voltage of the OLED itself»
    0xAF,  # «ekran açık¦display on»
)


class OLED(framebuf.FrameBuffer):  # «text, line, rect... hepsi framebuf'tan gelir.¦text, line, rect... all come from framebuf.»
    «ADRES¦ADDRESS» = 0x3C

    def __init__(self, i2c):
        self.i2c = i2c
        self.«resim¦picture» = bytearray(128 * 64 // 8)  # «Her nokta bir bit¦One bit for each dot»
        super().__init__(self.«resim¦picture», 128, 64, framebuf.MONO_VLSB)
        if i2c:
            self.«komut¦command»(«ACILIS¦START_UP»)

    def «komut¦command»(self, «baytlar¦data»):
        self.i2c.writeto(self.«ADRES¦ADDRESS», b"\x00" + bytes(«baytlar¦data»))  # «Baştaki 0x00: arkası komut¦0x00 in front: commands follow»

    def «goster¦show»(self):
        self.«komut¦command»((0x21, 0, 127, 0x22, 0, 7))  # «Bütün ekran: sütun 0-127, sayfa 0-7¦The whole screen: columns 0-127, pages 0-7»
        self.i2c.writevto(self.«ADRES¦ADDRESS», (b"\x40", self.«resim¦picture»))  # «0x40: arkası resim¦0x40: the picture follows»

    def «yazdir¦print_to_serial»(self, «en¦width», «boy¦height»):
        for y in range(0, «boy¦height», 2):  # «Bir karakter iki noktadır: üstteki ve alttaki.¦One character is two dots: upper and lower.»
            print("".join(" '.:"[self.pixel(x, y) + 2 * self.pixel(x, y + 1)] for x in range(«en¦width»)))
