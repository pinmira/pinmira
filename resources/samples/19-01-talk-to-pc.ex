name: «Bilgisayarla_Konus¦Talk_To_PC»
title: «Bilgisayardaki program kartla konuşsun¦Let a program on the computer talk to the board»
cat: serial
parts: «10 kΩ potansiyometre ya da herhangi bir analog algılayıcı¦10 kΩ potentiometer or any analog sensor»
wiring: «Potansiyometrenin yan uçları → 5V ve GND, orta ucu → A0¦Outer pins of the potentiometer → 5V and GND, middle pin → A0»
about: «Seri monitör yalnız gösterir; bilgisayardaki bir program ise kaydeder, çizer ve karar verir. Kart hep “hazır” der, bilgisayar cevap verince susar ve yalnız sorulunca konuşur: böylece iki taraf birbirinin sözünü kesmez. Bilgisayar üç saniye susarsa kart LED'i söndürür ve baştan selam verir.¦The serial monitor can only show; a program on the computer can store, draw and decide. The board keeps saying “ready”, stops once the computer answers and then speaks only when asked, so the two never talk at the same time. If the computer is silent for three seconds, the board turns the LED off and starts greeting again.»
try: «Önce monitörden read ve led,1 gönder ve cevapları gör. Sonra monitörü kapat (portu yalnız bir program kullanabilir), Python kur, proje klasöründe bir uçbirim aç ve “pip install pyserial”, ardından “python pc/konus.py” yaz. Potansiyometreyi çevir: LED'e artık bilgisayar karar verir.¦First send read and led,1 from the monitor and look at the answers. Then close the monitor (only one program can use the port), install Python, open a terminal in the project folder and type “pip install pyserial”, then “python pc/talk.py”. Turn the potentiometer: now the computer decides about the LED.»
---
const unsigned long «SESSIZLIK¦SILENCE» = 3000;  // ms

char «satir¦line»[16];
byte n = 0;
bool «uzun¦tooLong» = false, «bagli¦connected» = false;
unsigned long «sonSoz¦lastHeard» = 0;

void «cevapla¦answer»(const char *s) {
  if (strcmp(s, "read") == 0) {
    Serial.print("value,");  // «Her cevabın ilk sözcüğü türünü söyler; bilgisayar neyi çözdüğünü hep bilir.¦The first word of every answer tells its kind, so the computer always knows what it is reading.»
    Serial.print(millis());
    Serial.print(',');
    Serial.println(analogRead(A0));  // «0 ile 1023 arası¦from 0 to 1023»
  } else if (strcmp(s, "led,1") == 0 || strcmp(s, "led,0") == 0) {
    digitalWrite(LED_BUILTIN, s[4] == '1' ? HIGH : LOW);
    Serial.println("ok");
  } else {
    Serial.println("error,unknown");  // «Susmak yerine söyle: karşı taraf boşuna beklemesin.¦Say so instead of staying silent, or the other side waits in vain.»
  }
}

void setup() {
  pinMode(LED_BUILTIN, OUTPUT);
  Serial.begin(115200);
}

void loop() {
  static unsigned long «sonSelam¦lastGreeting» = 0;
  if (!«bagli¦connected» && millis() - «sonSelam¦lastGreeting» >= 500) {
    «sonSelam¦lastGreeting» = millis();
    Serial.println("ready");
  }
  if («bagli¦connected» && millis() - «sonSoz¦lastHeard» >= «SESSIZLIK¦SILENCE») {
    «bagli¦connected» = false;
    digitalWrite(LED_BUILTIN, LOW);  // «Yöneten yoksa çıkış güvenli durumda kalsın.¦Nobody is in charge: leave the output in a safe state.»
  }

  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\r') continue;
    if (c != '\n') {
      if (n < sizeof(«satir¦line») - 1) «satir¦line»[n++] = c;
      else «uzun¦tooLong» = true;
      continue;
    }
    «satir¦line»[n] = 0;
    n = 0;
    «bagli¦connected» = true;
    «sonSoz¦lastHeard» = millis();
    «cevapla¦answer»(«uzun¦tooLong» ? "" : «satir¦line»);
    «uzun¦tooLong» = false;
  }
}
---«pc/konus.py¦pc/talk.py»
"""«Kartla konuşan bilgisayar programı.

Kurulum : pip install pyserial
Çalıştır: python pc/konus.py          (kartı kendisi arar)
          python pc/konus.py COM5     (portu sen söylersin; Linux'ta /dev/ttyUSB0 gibi)
Durdur  : Ctrl+C. Ölçümler olcumler.csv dosyasına eklenir.¦A program on the computer that talks to the board.

Install: pip install pyserial
Start  : python pc/talk.py          (it looks for the board itself)
         python pc/talk.py COM5     (you name the port; on Linux something like /dev/ttyUSB0)
Stop   : Ctrl+C. The readings are added to readings.csv.»
"""
import csv
import sys
import time

import serial
from serial.tools import list_ports


def «kart_bul¦find_board»():
    """«Yalnız USB'den gelen portlara bakar; tek port varsa onu seçer.¦Looks at USB ports only and takes the port if there is just one.»"""
    «kapilar¦ports» = [p for p in list_ports.comports() if p.vid is not None]
    if len(«kapilar¦ports») == 1:
        return «kapilar¦ports»[0].device
    for p in «kapilar¦ports»:
        print(p.device, p.description)
    sys.exit("«Portu yazarak yeniden başlat, örneğin: python pc/konus.py COM5¦Start again with the name of the port, for example: python pc/talk.py COM5»")


def «selam_bekle¦wait_for_greeting»(«kart¦board»):
    """«Portu açmak birçok kartı yeniden başlatır. İlk soru o sırada kaybolur; bu yüzden önce kartın "ready" demesi beklenir.¦Opening the port restarts many boards, and a question sent meanwhile is lost. So wait until the board says "ready".»"""
    «son¦end» = time.monotonic() + 10
    while time.monotonic() < «son¦end»:
        if «kart¦board».readline().strip() == b"ready":
            return
    sys.exit("«Kart 10 saniyedir selam vermedi: program yüklü mü, port doğru mu?¦No greeting for 10 seconds: is the program on the board, is the port right?»")


def «sor¦ask»(«kart¦board», «soru¦question»):
    """«Bir satır yollar, bir cevap bekler. Geç kalmış eski bir cevap yenisiyle karışmasın diye önce tamponu boşaltır; cevap gelmezse boş liste döner.¦Sends a line and waits for one answer. It empties the buffer first, so that a late answer from before is not taken for the new one; returns an empty list if nothing comes.»"""
    «kart¦board».reset_input_buffer()
    «kart¦board».write(«soru¦question».encode("ascii") + b"\n")
    «son¦end» = time.monotonic() + 1
    while time.monotonic() < «son¦end»:
        «satir¦line» = «kart¦board».readline().decode("ascii", "backslashreplace").strip()
        if «satir¦line» != "ready":
            return «satir¦line».split(",") if «satir¦line» else []
    return []  # «Yalnız "ready" geliyor: kart yeniden başladı ve soru kayboldu.¦Only "ready" keeps coming: the board has restarted and the question is lost.»


def main():
    «kapi¦port» = sys.argv[1] if len(sys.argv) > 1 else «kart_bul¦find_board»()
    with serial.Serial(«kapi¦port», 115200, timeout=1) as «kart¦board», open("«olcumler¦readings».csv", "a", newline="") as «dosya¦file»:
        «selam_bekle¦wait_for_greeting»(«kart¦board»)
        «tablo¦table», «yanik¦lit» = csv.writer(«dosya¦file»), None  # «None: LED'in durumu bilinmiyor¦None: the state of the LED is not known»
        while True:
            «cevap¦answer» = «sor¦ask»(«kart¦board», "read")
            if len(«cevap¦answer») != 3 or «cevap¦answer»[0] != "value" or not «cevap¦answer»[2].isdigit():
                print("«cevap yok ya da bozuk¦no answer, or a damaged one»:", «cevap¦answer»)
                «yanik¦lit» = None
                continue
            «deger¦value» = int(«cevap¦answer»[2])
            «tablo¦table».writerow([time.strftime("%Y-%m-%d %H:%M:%S"), «deger¦value»])
            print(f"{«deger¦value»:5d} " + "#" * («deger¦value» * 60 // 1023))
            «istek¦wanted» = «deger¦value» > (480 if «yanik¦lit» else 540)
            if «istek¦wanted» != «yanik¦lit» and «sor¦ask»(«kart¦board», f"led,{int(«istek¦wanted»)}") == ["ok"]:
                «yanik¦lit» = «istek¦wanted»
            time.sleep(0.2)


try:
    main()
except KeyboardInterrupt:
    pass
except serial.SerialException as «hata¦error»:
    sys.exit(f"«Port açılamadı ya da kart çıkarıldı (monitör açık olabilir)¦Cannot use the port, or the board was unplugged (is the monitor open?)»: {«hata¦error»}")
