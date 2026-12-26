// Uses the parts of the ATmega2560 that differ from the 328P.
#include <EEPROM.h>
volatile int edges = 0;
void onEdge() { edges++; }

void setup() {
  Serial.begin(115200);
  pinMode(22, OUTPUT);
  digitalWrite(22, HIGH);
  analogWrite(44, 64);   // Timer 5
  analogWrite(6, 192);   // Timer 4
  analogWrite(4, 128);   // Timer 0
  attachInterrupt(digitalPinToInterrupt(2), onEdge, RISING);   // INT4
  attachInterrupt(digitalPinToInterrupt(21), onEdge, RISING);  // INT0
  EEPROM.write(4000, 42);
}

void loop() {
  Serial.print(analogRead(A0)); Serial.print(' ');
  Serial.print(analogRead(A15)); Serial.print(' ');
  Serial.print(edges); Serial.print(' ');
  Serial.print(EEPROM.read(4000)); Serial.print(' ');
  Serial.println(Serial.available() ? Serial.read() : 0);
  delay(10);
}
