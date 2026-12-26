name: «REPL_Ilk_Adimlar¦REPL_First_Steps»
title: «REPL'de ilk adımlar¦First steps in the REPL»
cat: python
lang: python
boards: pico
about: «Program hemen biter ama bir zamanlayıcı LED'i arkada yakıp söndürmeyi sürdürür. O sırada seri monitörde >>> işaretinden sonra komut yazabilir, çalışan nesnelere bakabilir ve onları değiştirebilirsin. Bu yazışmanın adı REPL'dir: oku, hesapla, yazdır, başa dön.¦The program ends at once, but a timer goes on blinking the LED in the background. Meanwhile you can type commands after the >>> in the serial monitor, look at the objects at work and change them. This conversation is called the REPL: read, evaluate, print, loop.»
try: «Her birini yazıp Enter'a bas: 7 * 6, sonra led.value(), sonra hiz(5), sonra dur(). En sonda dir(led) yaz: bir nesnenin bildiği bütün komutları sayar.¦Type each of these and press Enter: 7 * 6, then led.value(), then speed(5), then stop(). At the end type dir(led): it lists every command an object knows.»
---
from machine import Pin, Timer

led = Pin("LED", Pin.OUT)  # «Karttaki LED. Bu ad Pico'da ve Pico W'de aynıdır.¦The LED on the board. The name is the same on Pico and Pico W.»
timer = Timer()


def «degistir¦change»(t):  # «Zamanlayıcı kendini de gönderir; burada gerekmiyor.¦The timer also passes itself along; it is not needed here.»
    led.toggle()


def «hiz¦speed»(«kez¦times»):
    timer.init(freq=2 * «kez¦times», callback=«degistir¦change»)  # «Bir yanıp sönme iki değişimdir.¦One blink is two changes.»


def «dur¦stop»():
    timer.deinit()
    led.off()


«hiz¦speed»(1)
print("«Program bitti, LED calismayi surduruyor.¦The program has ended, the LED goes on.»")
print("«Dene: hiz(5)  dur()  led.value()  7 * 6¦Try: speed(5)  stop()  led.value()  7 * 6»")
