void setup() {
  Serial.begin(115200);
  Serial1.begin(9600);
  Serial3.begin(115200);
  Serial.println("start");
  Serial1.println("0123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789");
  Serial3.print("three\n");
  Serial.println("end");
}
void loop() {}
