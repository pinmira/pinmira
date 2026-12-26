volatile int counter = 0;
float ratio = 0.5f;

int addTwo(int value) {
  int result = value + 2;
  return result;
}

void setup() {
  Serial1.begin(115200);
}

void loop() {
  int before = counter;
  counter = addTwo(before);
  ratio = counter * 1.5f;
  Serial1.println(counter);
  delay(5);
}
