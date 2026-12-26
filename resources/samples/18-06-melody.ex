name: «Yazidan_Melodi¦Melody_From_Text»
title: «Yazıdan melodi¦A melody written as text»
cat: python
lang: python
boards: pico
parts: «Pasif buzzer, 220 Ω direnç¦Passive buzzer, 220 Ω resistor»
wiring: «GP16 → 220 Ω direnç → buzzer → GND¦GP16 → 220 Ω resistor → buzzer → GND»
about: «Melodi, nota adı ve uzunluktan oluşan düz bir yazıdır; program onu parçalara ayırıp çalar. Frekans tablosu yoktur: her yarım ses bir öncekinin 2^(1/12) katıdır, 12 yarım ses sonra frekans iki katına çıkar.¦The melody is plain text made of note names and lengths; the program takes it apart and plays it. There is no table of frequencies: every semitone is 2^(1/12) times the one before, so after 12 of them the frequency has doubled.»
try: «MELODI yazısını kendi şarkınla değiştir. g4 dördüncü oktavın sol notasıdır, # yarım ses tizleştirir, - susmaktır, iki noktadan sonraki sayı vuruştur.¦Replace the text TUNE with a song of your own. g4 is the G of the fourth octave, # makes it a semitone higher, - is a rest, and the number after the colon is the length in beats.»
---
import time
from machine import PWM, Pin

«MELODI¦TUNE» = "e4:1 e4:1 f4:1 g4:1 g4:1 f4:1 e4:1 d4:1 c4:1 c4:1 d4:1 e4:1 e4:1.5 d4:0.5 d4:2"
«VURUS¦BEAT» = 350  # «Milisaniye¦Milliseconds»
«NOTALAR¦NOTES» = ("c", "c#", "d", "d#", "e", "f", "f#", "g", "g#", "a", "a#", "b")

buzzer = PWM(Pin(16), freq=440, duty_u16=0)


def «frekans¦frequency»(«nota¦note»):
    «yarim_ses¦semitones» = «NOTALAR¦NOTES».index(«nota¦note»[:-1]) + 12 * int(«nota¦note»[-1])
    return round(440 * 2 ** ((«yarim_ses¦semitones» - 57) / 12))  # «a4, 57. yarım sestir ve 440 Hz'dir.¦a4 is semitone 57 and has 440 Hz.»


def «cal¦play»(«nota¦note», «vurus¦beats»):
    ms = int(«vurus¦beats» * «VURUS¦BEAT»)
    if «nota¦note» != "-":
        hz = «frekans¦frequency»(«nota¦note»)
        print(«nota¦note», hz, "Hz")
        buzzer.freq(hz)
        buzzer.duty_u16(32768)  # «Yarı yarıya açık kapalı¦Half of the time on, half off»
    time.sleep_ms(ms * 9 // 10)
    buzzer.duty_u16(0)  # «Kısa sessizlik olmadan aynı iki nota birbirine yapışır.¦Without a short silence two equal notes would melt into one.»
    time.sleep_ms(ms // 10)


try:
    for «parca¦item» in «MELODI¦TUNE».split():
        «nota¦note», «vurus¦beats» = «parca¦item».split(":")
        «cal¦play»(«nota¦note», float(«vurus¦beats»))
finally:
    buzzer.deinit()  # «Yarıda durdurulursa ses takılı kalmasın.¦So the sound does not hang when you stop it halfway.»
