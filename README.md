# 📡 PendTech Radar
### Arduino-Based Ultrasonic Radar System with Object Tracking

PendTech Radar is an Arduino-based ultrasonic radar project that detects nearby objects and visualizes their positions using distance measurements and servo-controlled scanning.

---

## 🌐 Overview

PendTech Radar is developed using an **Arduino UNO**, an **HC-SR04 ultrasonic sensor**, and an **SG90 servo motor**. The servo rotates the sensor across a scanning range while the ultrasonic sensor measures the distance to nearby objects.

By combining the scanning angle with the measured distance, the system demonstrates the basic working principles of a radar-like object detection system. It provides an affordable and interactive introduction to embedded systems and ultrasonic sensing.

## ✨ Features

| Feature | Description |
|---|---|
| 180° Scanning | Automatically scans the surrounding area by rotating the ultrasonic sensor. |
| Distance Measurement | Measures the distance of detected objects using ultrasonic waves. |
| Real-Time Data | Transmits angle and distance readings through serial communication. |
| Automated Operation | Uses a servo motor to control the scanning direction. |
| Low-Cost Implementation | Uses readily available electronic components. |
| Expandable Design | Can be extended with graphical visualization and object-tracking features. |

## 🛠️ Hardware Components

| Component | Purpose |
|---|---|
| Arduino UNO | Main microcontroller |
| HC-SR04 Ultrasonic Sensor | Object detection and distance measurement |
| SG90 Servo Motor | Controls the sensor's scanning angle |
| Jumper Wires | Electrical connections |
| Breadboard | Circuit assembly |
| USB Cable | Power supply and programming |

## 💻 Software Requirements

| Software / Library | Purpose |
|---|---|
| Arduino IDE | Writing and uploading the Arduino program |
| Arduino Servo Library (`Servo.h`) | Controlling the servo motor |
| Serial Monitor | Viewing angle and distance readings |
| Processing IDE *(if using the visualizer)* | Displaying radar-style output |

## 🔌 Circuit Connections

Use the following pin connections to assemble the circuit:

| Component | Component Pin | Arduino UNO Pin |
|---|---|---|
| HC-SR04 Ultrasonic Sensor | VCC | 5V |
| HC-SR04 Ultrasonic Sensor | GND | GND |
| HC-SR04 Ultrasonic Sensor | TRIG | Digital Pin 10 |
| HC-SR04 Ultrasonic Sensor | ECHO | Digital Pin 11 |
| SG90 Servo Motor | Signal | Digital Pin 9 |
| SG90 Servo Motor | VCC | 5V |
| SG90 Servo Motor | GND | GND |

> **Note:** Ensure that all components share a common ground. If the servo causes unstable operation, use a suitable external 5V supply for the servo and connect its ground to the Arduino ground.

## ⚙️ Working Principle

The system operates through the following sequence:

1. **Initialization:** The Arduino initializes the ultrasonic sensor and servo motor.
2. **Angular Scanning:** The servo rotates the sensor across the scanning range.
3. **Ultrasonic Transmission:** The HC-SR04 emits an ultrasonic pulse.
4. **Echo Reception:** The sensor receives the sound wave reflected by an object.
5. **Distance Calculation:** The Arduino calculates the distance using the echo travel time.
6. **Data Transmission:** The measured angle and distance are sent through serial communication.
7. **Continuous Scanning:** The servo changes direction and repeats the process.

This continuous process produces radar-like scanning data.

## 🧮 Distance Calculation

The distance is calculated from the time taken by the ultrasonic pulse to travel to an object and return.

**Formula:**

```text
Distance = (Time × Speed of Sound) / 2
```

The result is divided by 2 because the measured time includes the outgoing and returning journey of the ultrasonic wave.

## 📂 Project Structure

The repository contains the following source files:

```text
PendTech-Radar/
│
├── Arduino Uno Code.ino
├── Processing Code.pde
└── README.md
```

- **Arduino Uno Code.ino** – Controls the ultrasonic sensor and servo motor and sends readings over serial communication.
- **Processing Code.pde** – Used for radar-style graphical visualization, where supported by the project setup.
- **README.md** – Project documentation and setup instructions.

## 🚀 Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/nehareddies/PendTech-Radar.git
```

### 2. Open the Arduino Code

1. Open the cloned project folder.
2. Launch the Arduino IDE.
3. Open `Arduino Uno Code.ino`.
4. Connect the Arduino UNO to your computer using a USB cable.
5. Select **Arduino UNO** under **Tools → Board**.
6. Select the correct port under **Tools → Port**.

### 3. Upload the Program

Upload the Arduino sketch to the board and make sure the circuit is connected according to the pin-connection table.

### 4. View the Output

Open the Arduino Serial Monitor and set the baud rate to **9600**. You should see continuous angle and distance readings.

### 5. Run the Processing Visualizer *(if applicable)*

If you are using the Processing visualization:

1. Open `Processing Code.pde` in the Processing IDE.
2. Select the serial port connected to the Arduino.
3. Ensure the baud rate and serial data format match the Arduino program.
4. Run the sketch to view the radar-style display.

## 📊 Serial Output

The Arduino transmits readings in the following format:

```text
angle,distance
```

**Example:**

```text
0,45
15,38
30,25
45,18
60,12
```

| Value | Meaning |
|---|---|
| First value | Servo scanning angle in degrees |
| Second value | Measured distance in centimetres |
| `-1` | No valid ultrasonic echo was received |

## 🎯 Applications

The concepts demonstrated in this project can be applied to:

- Basic obstacle detection systems.
- Robotics and autonomous navigation.
- Proximity sensing.
- Embedded systems experimentation.
- Educational demonstrations of ultrasonic sensing.

## 🔮 Future Enhancements

- Develop an improved graphical radar visualization interface.
- Integrate more advanced real-time object tracking.
- Improve detection reliability and scanning performance.
- Introduce wireless data transmission.
- Extend the system with additional sensors.
- Explore integration with robotics and IoT applications.

## 👥 Project Team

**Developed as an academic engineering project.**

| Team Member |
|---|
| Mokshaprajit B |
| Neha Reddy |

## 📜 License

This project is intended for educational and experimental purposes. Refer to the repository's `LICENSE` file for applicable usage and distribution terms.

---

<p align="center">
  <strong>PendTech Radar</strong><br>
  Exploring Embedded Systems Through Innovation.
</p>
