name: «Kesmeli_Dugme¦Button_With_IRQ»
title: «Kesmeyle düğme sayacı¦Count button presses with an interrupt»
cat: python
lang: python
boards: pico
parts: «Düğme¦Push button»
wiring: «GP14 → düğme → GND¦GP14 → button → GND»
about: «Düğmeye basınca pin işlevi kendiliğinden çağırır; ana döngü düğmeye hiç bakmaz. Düğmenin metali her basışta ve bırakışta birkaç kez sıçrar. Bu yüzden bir basış, ancak pin ondan önce 30 ms sakin kaldıysa sayılır.¦When the button is pressed the pin calls the function by itself; the main loop never looks at the button. The metal inside bounces a few times at every press and release. So a press only counts if the pin was quiet for 30 ms before it.»
try: «SAKIN değerini 0 yap ve gerçek bir düğmeye birkaç kez bas: bir basış bazen iki, üç sayılır.¦Set QUIET to 0 and press a real button a few times: one press sometimes counts as two or three.»
---
import time
from machine import Pin

«SAKIN¦QUIET» = 30  # «Milisaniye¦Milliseconds»
«dugme¦button» = Pin(14, Pin.IN, Pin.PULL_UP)  # «Boşta 1, basılıyken 0 okunur.¦Reads 1 when free and 0 while pressed.»
led = Pin("LED", Pin.OUT)
«sayi¦count» = 0
«son¦last» = time.ticks_ms()


def «degisti¦changed»(pin):
    global «sayi¦count», «son¦last»  # «Bunlar olmadan işlev kendi içinde yeni değişkenler açardı.¦Without this line the function would make new variables of its own.»
    «simdi¦now» = time.ticks_ms()
    if pin.value() == 0 and time.ticks_diff(«simdi¦now», «son¦last») > «SAKIN¦QUIET»:
        «sayi¦count» += 1
        led.toggle()
    «son¦last» = «simdi¦now»  # «Her sıçrama süreyi baştan başlatır.¦Every bounce starts the time again.»


«dugme¦button».irq(«degisti¦changed», Pin.IRQ_FALLING | Pin.IRQ_RISING)

print("«Dugmeye bas¦Press the button»")
«yazilan¦shown» = 0
while True:
    if «sayi¦count» != «yazilan¦shown»:
        «yazilan¦shown» = «sayi¦count»
        print("«Basis¦Presses»:", «yazilan¦shown»)
    time.sleep_ms(200)  # «Asıl işin burada olurdu. Basışlar bu sırada da sayılır.¦Your real work would be here. Presses are counted meanwhile.»
