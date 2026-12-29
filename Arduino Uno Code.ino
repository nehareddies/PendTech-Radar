#include <Servo.h>

const int TRIG = 10, ECHO = 11, SERVO_PIN = 7;
const int TRACK_CM = 40;
const int WINDOW = 15;

Servo servo;
int angle = 0, dir = 2;
int target = 0, scanDir = 1, misses = 0;
bool trackMode = false, tracking = false;

void setup() {
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);
  Serial.begin(9600);
  servo.attach(SERVO_PIN);
  servo.write(0);
  delay(500);
}

// tell Processing the lock angle (-1 = no lock)
void sendLock(int a) {
  Serial.print("L");
  Serial.print(a);
  Serial.print(".");
}

void checkMode() {
  while (Serial.available() > 0) {
    char c = Serial.read();
    if (c == 'T') trackMode = true;
    if (c == 'N') {
      trackMode = false;
      if (tracking) angle = target;
      tracking = false;
      sendLock(-1);
    }
  }
}

int readDistance() {
  digitalWrite(TRIG, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);
  long t = pulseIn(ECHO, HIGH, 25000);
  return t * 0.034 / 2;
}

int look(int a) {
  servo.write(a);
  delay(30);
  int d = readDistance();
  Serial.print(a);
  Serial.print(",");
  Serial.print(d);
  Serial.print(".");
  return d;
}

bool isHit(int d) { return d > 2 && d < TRACK_CM; }

void search() {
  angle = constrain(angle + dir, 0, 180);
  if (angle == 0 || angle == 180) dir = -dir;
  if (isHit(look(angle)) && trackMode && isHit(look(angle))) {
    tracking = true;
    target = angle;
    misses = 0;
    sendLock(target);
  }
}

void track() {
  int lo = constrain(target - WINDOW, 0, 180);
  int hi = constrain(target + WINDOW, 0, 180);
  int first = 181, last = -1;

  int a = (scanDir > 0) ? lo : hi;
  while (a >= lo && a <= hi) {
    if (isHit(look(a))) {
      first = min(first, a);
      last = max(last, a);
    }
    a += 3 * scanDir;
  }
  scanDir = -scanDir;

  if (last >= 0) {
    target = (first + last) / 2;
    misses = 0;
    sendLock(target);
  } else if (++misses >= 2) {
    tracking = false;
    angle = target;
    sendLock(-1);
  }
}

void loop() {
  checkMode();
  if (tracking) track();
  else search();
}