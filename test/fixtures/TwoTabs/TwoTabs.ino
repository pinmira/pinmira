#include <Wire.h>
#include "motor.h"

struct Point { int x; int y; };
volatile int pulses = 0;
Motor motor(3);

void setup() {
  Serial.begin(115200);
  Wire.begin();
  pinMode(2, INPUT_PULLUP);
  report("ready", scaled(4));
}

void loop() {
  Point p = { analogRead(A0), pulses };
  report("x", lengthOf(p));
  motor.run(p.x / 4);
  String line = String(p.y);
  line += '\n';
  Serial.print(line);
  delay(100);
}

float lengthOf(Point p) { return sqrt((float)p.x * p.x + (float)p.y * p.y); }
