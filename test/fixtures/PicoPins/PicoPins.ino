void setup() {
  Serial.begin(115200);
  pinMode(LED_BUILTIN, OUTPUT);
  pinMode(5, INPUT_PULLUP);
  analogWrite(2, 64);
}

void loop() {
  digitalWrite(LED_BUILTIN, HIGH);
  Serial.printf("%d %d %d\n", analogRead(A0), digitalRead(5), Serial.available() ? Serial.read() : 0);
  delay(20);
}
