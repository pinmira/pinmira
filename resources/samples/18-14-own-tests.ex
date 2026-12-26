name: «Islevlerini_Sina¦Test_Your_Functions»
title: «Kendi işlevlerini sına¦Test your own functions»
cat: python
lang: python
boards: pico
about: «Adı test_ ile başlayan her işlevi bulup çalıştırır ve sonunda kaçının geçtiğini söyler. Sınanan işlevler ayrı bir dosyadadır; pin ya da algılayıcı istemedikleri için masada, parça bağlamadan denenebilirler. Birinde bilerek bırakılmış bir hata var.¦Finds and runs every function whose name starts with test_ and tells you at the end how many passed. The functions under test are in a file of their own; they need no pin and no sensor, so you can try them at your desk without any parts. One of them has a mistake left in on purpose.»
try: «Kalan testin gösterdiği satıra bak ve lib/hesap.py içindeki hatayı bul. İpucu: 127,5 hangi tam sayı olmalı? Kartta denemek için Karta yaz komutunu kullan, çünkü iki dosya var.¦Look at the line the failing test points to and find the mistake in lib/sums.py. Hint: which whole number should 127.5 become? On a board use Write to board, because there are two files.»
---
import sys

from «hesap¦sums» import «dakika¦minutes», «oranla¦scale», «sinirla¦limit»


def «test_sinirla¦test_limit»():
    assert «sinirla¦limit»(5, 0, 10) == 5
    assert «sinirla¦limit»(-3, 0, 10) == 0
    assert «sinirla¦limit»(99, 0, 10) == 10


def «test_dakika¦test_minutes»():
    assert «dakika¦minutes»("00:00") == 0
    assert «dakika¦minutes»("07:30") == 450
    assert «dakika¦minutes»("23:59") == 1439


def «test_dakika_yanlis_saat¦test_minutes_bad_time»():
    for «yazi¦text» in ("24:00", "12:60", "«ogle¦noon»", ""):
        try:
            «dakika¦minutes»(«yazi¦text»)
        except ValueError:
            continue  # «Beklenen budur.¦This is what we expect.»
        assert False, "«hata vermeliydi¦should have been refused»: " + repr(«yazi¦text»)


def «test_oranla¦test_scale»():
    assert «oranla¦scale»(0, 100, 255) == 0
    assert «oranla¦scale»(100, 100, 255) == 255
    assert «oranla¦scale»(50, 100, 255) == 128, «oranla¦scale»(50, 100, 255)


def «hepsini_calistir¦run_all»():
    «gecen¦passed» = «kalan¦failed» = 0
    for «ad¦name», «nesne¦thing» in sorted(globals().items()):
        if not «ad¦name».startswith("test_"):
            continue
        try:
            «nesne¦thing»()
            «gecen¦passed» += 1
            print("«gecti¦ok»    ", «ad¦name»)
        except Exception as «hata¦error»:  # «Biri kalsa da ötekiler çalışsın.¦The others should run even if one fails.»
            «kalan¦failed» += 1
            print("«KALDI¦FAILED»", «ad¦name»)
            sys.print_exception(«hata¦error»)
    print(«gecen¦passed», "«gecti¦passed»,", «kalan¦failed», "«kaldi¦failed»")


«hepsini_calistir¦run_all»()
---lib/«hesap¦sums».py
"""«Pin ve saat istemeyen küçük hesaplar¦Small calculations that need no pin and no clock»"""


def «sinirla¦limit»(x, «en_az¦low», «en_cok¦high»):
    return max(«en_az¦low», min(«en_cok¦high», x))


def «dakika¦minutes»(«yazi¦text»):
    """«"07:30" gibi bir saati gün başından beri geçen dakikaya çevirir¦Turns a time such as "07:30" into minutes since midnight»"""
    «saat¦hour», «dk¦minute» = [int(x) for x in «yazi¦text».split(":")]  # «Yanlış yazıda ValueError verir.¦Raises ValueError for a wrong text.»
    if not (0 <= «saat¦hour» < 24 and 0 <= «dk¦minute» < 60):
        raise ValueError(«yazi¦text»)
    return «saat¦hour» * 60 + «dk¦minute»


def «oranla¦scale»(x, «tam¦full», «yeni_tam¦new_full»):
    """«0-tam aralığını 0-yeni_tam aralığına çevirir¦Moves the range 0 to full to the range 0 to new_full»"""
    return x * «yeni_tam¦new_full» // «tam¦full»
