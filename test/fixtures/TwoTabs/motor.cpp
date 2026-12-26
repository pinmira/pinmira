#include "motor.h"
#include <Arduino.h>

Motor::Motor(int pin) : pin_(pin) {}
void Motor::run(int speed) { analogWrite(pin_, constrain(speed, 0, 255)); }
