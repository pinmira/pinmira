#pragma once
class Motor {
 public:
  explicit Motor(int pin);
  void run(int speed);

 private:
  int pin_;
};
