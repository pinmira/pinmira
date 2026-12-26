name: «Bitlere_Sigdir¦Pack_Into_Bits»
title: «Bitlere sığdır: bayraklar ve bit alanları¦Pack into bits: flags and bit fields»
cat: memory
about: «Bir bool tek bit bilgi için bütün bir bayt harcar. Bayraklarla sekiz evet/hayır bir bayta, bit alanlarıyla bir tarih iki bayta sığar. Az RAM'de, radyo paketinde ve çip yazmaçlarında hep bu yöntem kullanılır.¦A bool spends a whole byte on one bit of information. With flags, eight yes/no values fit into a byte, and with bit fields a date fits into two. The same method is used when RAM is short, in radio packets and in chip registers.»
try: «Yıl alanını 7 yerine 5 bit yap: 26 sığar ama 40 yılı 8 olur. Alanın kaç değer tutacağını önce hesapla.¦Give the year 5 bits instead of 7: 26 still fits, but 40 becomes 8. Work out first how many values a field must hold.»
---
enum : uint8_t {  // «Her bayrak tek bir bittir.¦Each flag is a single bit.»
  «KAPI¦DOOR» = 1 << 0,
  «ISIK¦LIGHT» = 1 << 1,
  «POMPA¦PUMP» = 1 << 2,
  ALARM = 1 << 7
};

struct «Tarih¦Date» {
  uint16_t «gun¦day» : 5;  // 0 ... 31
  uint16_t «ay¦month» : 4;  // 0 ... 15
  uint16_t «yil¦year» : 7;  // «0 ... 127, 2000'den başlayarak¦0 ... 127, counted from 2000»
};
struct «GenisTarih¦WideDate» {
  int «gun¦day», «ay¦month», «yil¦year»;
};

void «yaz¦show»(const char *«is¦what», uint8_t d) {
  for (int i = 7; i >= 0; i--) Serial.print(bitRead(d, i));
  Serial.print("  ");
  Serial.println(«is¦what»);
}

void setup() {
  Serial.begin(115200);
  uint8_t d = 0;
  d |= «KAPI¦DOOR» | ALARM;
  «yaz¦show»("|=  «kapi ve alarm acildi¦door and alarm set»", d);
  d &= ~«KAPI¦DOOR»;
  «yaz¦show»("&= ~ «kapi silindi, alarm ayni kaldi¦door cleared, alarm unchanged»", d);
  d ^= «ISIK¦LIGHT»;
  «yaz¦show»("^=  «isik ters cevrildi¦light flipped»", d);
  if (d & ALARM) Serial.println("&   «alarm acik¦alarm is set»");
  if (!(d & («KAPI¦DOOR» | «POMPA¦PUMP»))) Serial.println("&   «kapi da pompa da kapali¦neither door nor pump is set»");

  «Tarih¦Date» t = {29, 10, 26};
  Serial.print(t.«gun¦day»);
  Serial.print('.');
  Serial.print(t.«ay¦month»);
  Serial.print('.');
  Serial.println(2000 + t.«yil¦year»);
  Serial.print("sizeof: ");
  Serial.print(sizeof(«Tarih¦Date»));
  Serial.print(" / ");
  Serial.println(sizeof(«GenisTarih¦WideDate»));  // «int ile 6 bayt, 32 bitlik kartta 12¦With int 6 bytes, 12 on a 32-bit board»
}

void loop() {}
