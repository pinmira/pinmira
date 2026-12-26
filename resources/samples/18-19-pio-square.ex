name: «PIO_Kare_Dalga¦PIO_Square_Wave»
title: «PIO ile kare dalga¦A square wave from the PIO»
cat: python
lang: python
boards: pico
parts: «LED, 220 Ω direnç¦LED, 220 Ω resistor»
wiring: «GP15 → direnç → LED → GND¦GP15 → resistor → LED → GND»
about: «PIO, pinleri işlemciden bağımsız süren küçük bir devredir; programını MicroPython içinde, Python işlevi gibi yazarsın. Buradaki iki komut pini açar ve kapatır, köşeli ayraçtaki sayı fazladan beklenen çevrimdir. Python yalnız başlatır ve bir kesmeyle darbeleri sayarak sonucu ölçer.¦A PIO is a small circuit that drives pins independently of the processor; you write its program inside MicroPython like a Python function. The two instructions here switch the pin on and off, and the number in brackets is extra waiting cycles. Python only starts it and then checks the result by counting pulses with an interrupt.»
try: «Listeye 40 ekle: LED gözle görülür biçimde titrer, ölçüm yine tutar. Simülatörde de sayılar doğru çıkar.¦Add 40 to the list: the LED flickers visibly and the measurement still agrees. The numbers are right in the simulator too.»
---
import time
import rp2
from machine import Pin

led = Pin(15, Pin.OUT)
«sayi¦count» = 0


@rp2.asm_pio(set_init=rp2.PIO.OUT_LOW)
def «kare¦square»():
    set(pins, 1) [31]  # «1 çevrim iş + 31 çevrim bekleme¦1 cycle of work + 31 cycles of waiting»
    set(pins, 0) [31]  # «Sondan başa dönüş çevrim harcamaz: bir dalga tam 64 çevrimdir.¦Going back to the start costs nothing: one wave is exactly 64 cycles.»


def «say¦count_up»(pin):
    global «sayi¦count»
    «sayi¦count» += 1


for hz in (100, 440, 1000):
    «dalga¦wave» = rp2.StateMachine(0, «kare¦square», freq=64 * hz, set_base=led)
    «dalga¦wave».active(1)
    «sayi¦count» = 0
    led.irq(«say¦count_up», Pin.IRQ_RISING)  # «Çıkış pini de kesme verebilir.¦An output pin can give interrupts too.»
    time.sleep(1)
    led.irq(None)
    «dalga¦wave».active(0)
    print("«istenen¦asked for»", hz, "Hz, «sayilan¦counted»", «sayi¦count»)

«dalga¦wave».active(1)
print("«Son dalga surerken Python bosta.¦The last wave goes on while Python has nothing to do.»")
