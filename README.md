# 📡 PendTech Radar -- Arduino-Based Ultrasonic Radar System

An Arduino-based ultrasonic radar system that detects nearby objects and
visualizes their positions using ultrasonic distance measurement and
servo-controlled scanning.

## 🌐 Overview

**PendTech Radar** is a mini radar system developed using an Arduino
UNO, an ultrasonic sensor and a servo motor. The system continuously
scans its surroundings by rotating the ultrasonic sensor across a
specified angular range and measuring the distance of objects detected.

By combining angular positioning with distance measurements, the project
demonstrates the fundamental working principles of a radar-like object
detection system.

The project aims to provide a simple, affordable and interactive
demonstration of object detection using embedded systems.

## ✨ Features

-   **180° Scanning:** Automatically scans the surroundings by rotating
    the ultrasonic sensor.
-   **Distance Measurement:** Measures the distance of detected objects
    using ultrasonic waves.
-   **Real-Time Data:** Continuously transmits angle and distance
    readings through serial communication.
-   **Automated Operation:** Uses a servo motor to control the scanning
    direction.
-   **Low-Cost Implementation:** Built using readily available
    electronic components.
-   **Expandable Design:** Can be further developed with graphical
    interfaces and advanced object tracking.

## 🛠️ Hardware Components

  -----------------------------------------------------------------------
  Component                           Purpose
  ----------------------------------- -----------------------------------
  Arduino UNO                         Main microcontroller

  HC-SR04 Ultrasonic Sensor           Object detection and distance
                                      measurement

  SG90 Servo Motor                    Controls the scanning angle

  Jumper Wires                        Electrical connections

  Breadboard                          Circuit assembly

  USB Cable                           Power supply and programming
  -----------------------------------------------------------------------

## 💻 Software Requirements

-   Arduino IDE
-   Arduino Servo Library (`Servo.h`)
-   Serial Monitor (for viewing sensor readings)

## 🔌 Circuit Connections

The following connections are used in the project:

  Component Pin     Arduino UNO Pin
  ----------------- -----------------
  Ultrasonic VCC    5V
  Ultrasonic GND    GND
  Ultrasonic TRIG   Digital Pin 10
  Ultrasonic ECHO   Digital Pin 11
  Servo Signal      Digital Pin 9
  Servo VCC         5V
  Servo GND         GND

## ⚙️ Working Principle

The system operates through the following sequence:

1.  **Initialization:** The Arduino initializes the ultrasonic sensor
    and servo motor.
2.  **Angular Scanning:** The servo motor rotates the ultrasonic sensor
    from 0° to 180°.
3.  **Ultrasonic Transmission:** The HC-SR04 emits an ultrasonic pulse.
4.  **Echo Reception:** The sensor receives the reflected sound wave
    from an object.
5.  **Distance Calculation:** The Arduino calculates the distance based
    on the time taken by the sound wave to travel to the object and
    return.
6.  **Data Transmission:** The measured angle and distance are
    transmitted through serial communication.
7.  **Continuous Scanning:** The servo reverses direction and repeats
    the scanning process.

This creates a continuous radar-like scanning mechanism.

## 🧮 Distance Calculation

The distance is calculated using the time taken by the ultrasonic pulse
to travel to the object and return.

**Formula:**

`Distance = (Time × Speed of Sound) / 2`

The division by 2 accounts for the round-trip journey of the ultrasonic
wave.

## 📂 Project Structure

``` text
PendTech-Radar/
│
├── Arduino/
│   └── radar.ino
│
├── README.md
│
└── LICENSE
```

*The folder structure may be updated as the repository develops.*

## 🚀 Getting Started

Follow these steps to run the project:

1.  Clone this repository:

    ``` bash
    git clone https://github.com/YOUR-USERNAME/PendTech-Radar.git
    ```

2.  Open the project folder.

3.  Open the `.ino` file using Arduino IDE.

4.  Connect the Arduino UNO to your computer.

5.  Select **Arduino UNO** under Tools → Board.

6.  Select the appropriate COM port.

7.  Upload the code to the Arduino.

8.  Open the Serial Monitor and set the baud rate to **9600**.

9.  Observe the continuous angle and distance readings.

## 📊 Serial Output

The system transmits readings in the following format:

``` text
angle,distance
```

Example:

``` text
0,45
15,38
30,25
45,18
60,12
```

Here: - The first value represents the servo scanning angle in
degrees. - The second value represents the measured distance in
centimetres. - A value of `-1` indicates that no valid ultrasonic echo
was received.

## 🎯 Applications

The underlying concepts demonstrated in this project can be applied to:

-   Basic obstacle detection systems.
-   Robotics and autonomous navigation.
-   Proximity sensing.
-   Embedded systems experimentation.
-   Educational demonstrations of ultrasonic sensing.

## 🔮 Future Enhancements

-   Develop a graphical radar visualization interface.
-   Integrate real-time object tracking.
-   Improve detection accuracy and scanning performance.
-   Introduce wireless data transmission.
-   Extend the system with additional sensors.
-   Explore integration with robotics and IoT applications.

## 👥 Project Team

Developed as an academic engineering project.

**Team Members:** - \[Member 1\] - \[Member 2\] - \[Member 3\] -
\[Member 4\]

## 📜 License

This project is intended for educational and experimental purposes.
Refer to the repository's LICENSE file for usage and distribution terms.

------------------------------------------------------------------------

**PendTech Radar \| Exploring Embedded Systems Through Innovation.**
