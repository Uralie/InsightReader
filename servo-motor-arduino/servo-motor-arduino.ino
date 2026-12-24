// Transcribed from IMG_9514. Original test timing retained.
#include <Servo.h>
const int servo1Pin = 9;
const int motor1in1 = 10;
const int motor1in2 = 11;
Servo servo1;

void setup() {
  servo1.attach(servo1Pin);
  servo1.write(180);
  pinMode(motor1in1, OUTPUT);
  pinMode(motor1in2, OUTPUT);
}

void loop() {
  //digitalWrite(motor1in1, LOW);
  analogWrite(motor1in2, 200);
  delay(250);
  analogWrite(motor1in2, 0);
  delay(1000);
  for (int i = 180; i > 0; i--){
    servo1.write(i);
    delay(20);
  }
  delay(100);
  servo1.write(180);
  delay(500);
}
