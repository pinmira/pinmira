name: «Kendi_Modulun¦Your_Own_Module»
title: «Kendi modülün: düğme sınıfı¦A module of your own: a button class»
cat: python
lang: python
boards: pico
parts: «2 düğme¦2 push buttons»
wiring: «GP14 → düğme → GND. GP13 → düğme → GND¦GP14 → button → GND. GP13 → button → GND»
about: «Düğmeyle ilgili her şey lib/dugme.py dosyasındaki sınıftadır: sıçramayı temizler, kısa ve uzun basmayı ayırır. Ana program yalnız ne yapılacağını söyler. Aynı dosyayı başka projene kopyalayıp orada da kullanabilirsin.¦Everything about buttons is in the class in lib/button.py: it removes the bouncing and tells short from long presses. The main program only says what should happen. You can copy the same file into another project and use it there.»
try: «Düğmelerden birini bir saniye basılı tut. Kartta denemek için Karta yaz komutunu kullan: Çalıştır yalnız açık dosyayı gönderir, lib içindeki modül ise kartta durmalıdır.¦Hold one of the buttons for a second. On a board use Write to board: Run sends only the open file, but the module in lib has to be on the board.»
---
import time
from machine import Pin
from «dugme¦button» import «Dugme¦Button»

led = Pin("LED", Pin.OUT)


def «hepsi_kapali¦all_off»():
    led.off()
    print("«uzun basildi: kapali¦long press: off»")


«dugmeler¦buttons» = (
    «Dugme¦Button»(14, «kisa¦short»=led.toggle, «uzun¦long»=«hepsi_kapali¦all_off»),
    «Dugme¦Button»(13, «kisa¦short»=lambda: print("«ikinci dugme¦second button»")),
)

print("«Kisa ya da uzun bas¦Press short or long»")
while True:
    for d in «dugmeler¦buttons»:
        d.«bak¦check»()
    time.sleep_ms(5)
---lib/«dugme¦button».py
"""«GND'ye bağlı düğme: kısa ve uzun basma¦A button to GND: short and long presses»"""
import time
from machine import Pin

«SICRAMA¦BOUNCE» = 20  # «Milisaniye: bundan hızlı değişim sıçramadır.¦Milliseconds: anything that changes faster is bouncing.»


class «Dugme¦Button»:
    def __init__(self, pin, «kisa¦short»=None, «uzun¦long»=None, «uzun_ms¦long_ms»=800):
        self.pin = Pin(pin, Pin.IN, Pin.PULL_UP)
        self.«kisa¦short», self.«uzun¦long», self.«uzun_ms¦long_ms» = «kisa¦short», «uzun¦long», «uzun_ms¦long_ms»
        self.«basili¦down» = False
        self.«bitti¦done» = True  # «Bu basış için iş yapıldı mı?¦Has this press been dealt with?»
        self.«degisim¦changed» = time.ticks_ms()

    def «bak¦check»(self):
        """«Döngüde sık sık çağır.¦Call this often in your loop.»"""
        # «abs: düğmeye 6 günden uzun süre basılmazsa ticks_diff eksiye döner.¦abs: when nobody presses for more than 6 days, ticks_diff turns negative.»
        «gecen¦passed» = abs(time.ticks_diff(time.ticks_ms(), self.«degisim¦changed»))
        «basili¦down» = self.pin.value() == 0
        if «basili¦down» != self.«basili¦down» and «gecen¦passed» > «SICRAMA¦BOUNCE»:
            self.«basili¦down» = «basili¦down»
            self.«degisim¦changed» = time.ticks_ms()
            if «basili¦down»:
                self.«bitti¦done» = False
            elif not self.«bitti¦done» and self.«kisa¦short»:
                self.«kisa¦short»()
        elif self.«basili¦down» and not self.«bitti¦done» and «gecen¦passed» >= self.«uzun_ms¦long_ms»:
            self.«bitti¦done» = True  # «Bırakınca kısa basma da sayılmasın.¦So that letting go does not count as a short press too.»
            if self.«uzun¦long»:
                self.«uzun¦long»()
