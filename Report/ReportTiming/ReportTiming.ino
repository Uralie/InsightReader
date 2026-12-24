// Transcribed from Figure 3. Comments and spacing condensed.
#include <Servo.h>
const int servo1Pin = 9;
const int motor1in1 = 10;
const int motor1in2 = 11;
Servo servo1;
void setup(){
  servo1.attach(servo1Pin);
  servo1.write(180);
  pinMode(motor1in1,OUTPUT);
  pinMode(motor1in2,OUTPUT);
}
void loop(){
  //digitalWrite(motor1in1, LOW);
  analogWrite(motor1in2,70);
  delay(500);
  analogWrite(motor1in2,0);
  delay(1000);
  servo1.write(0);
  delay(1000);
  servo1.write(180);
  delay(500);
}
