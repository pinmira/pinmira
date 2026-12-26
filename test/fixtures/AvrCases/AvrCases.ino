// Cases that a source-level debugger gets wrong easily.
struct Flags { uint8_t ready : 1; uint8_t mode : 3; uint8_t err : 1; int16_t level : 5; uint16_t rest : 11; };
struct Led { static int count; int pin; void on() { digitalWrite(pin, HIGH); count++; } };
volatile Flags flags = {1, 2, 0, -3, 700};
int Led::count = 7;
Led led = {9};
volatile long result;
__attribute__((noinline)) long mix(long a, long b, long c) {
  long x = a * b;
  long y = b * c + result;
  return x ^ y;
}
__attribute__((noinline)) unsigned long tickA() { static unsigned long last_ms = 11; last_ms += 1; return last_ms; }
__attribute__((noinline)) unsigned long tickB() { static unsigned long last_ms = 500; last_ms += 2; return last_ms; }
void setup() {
  Serial.begin(115200);
  led.on();
}
void loop() {
  flags.rest = flags.rest;  // Keeps the variable in the program.
  result = mix(tickA(), tickB(), 3);
  led.on();
  Serial.println(result);
}
