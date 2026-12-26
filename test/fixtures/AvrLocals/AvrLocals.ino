volatile long total = 0;

int scale(int value, byte factor) {
  int result = value * factor;
  total += result;
  return result;
}

long readAll(int count) {
  long sum = 0;
  int samples[3] = {1, 2, 3};
  for (int i = 0; i < count; i++) {
    samples[i % 3] = scale(i, 3);
    sum += samples[i % 3];
    Serial.println(sum);
  }
  return sum;
}

void setup() {
  Serial.begin(115200);
}

void loop() {
  float ratio = readAll(4) / 2.0;
  Serial.println(ratio);
  delay(10);
}
