void report(const char *name, float value) {
  Serial.print(name);
  Serial.println(value);
}

float scaled(int v) { return v * 0.5f; }
