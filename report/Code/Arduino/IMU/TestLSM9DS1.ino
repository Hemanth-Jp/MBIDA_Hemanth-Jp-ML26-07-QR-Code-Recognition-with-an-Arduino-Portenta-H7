/**
 * @file TestLSM9DS1.ino
 * @brief Motion detection and LED indication using the LSM9DS1 IMU sensor.
 *
 * This sketch reads accelerometer data from the LSM9DS1 sensor and turns on 
 * specific LEDs based on detected motion direction:
 * - **LED1 (pin 13):** Lights up for up/down movement (X-axis).
 * - **LED2 (pin 14):** Lights up for left/right movement (Y-axis).
 * - **LED3 (pin 15):** Indicates IMU initialization status.
 *
 * The code can be used for basic gesture detection, motion monitoring, 
 * or visual debugging of IMU readings in embedded applications.
 *
 * @details
 * Hardware: Arduino Nano 33 BLE Sense, or any compatible board with an LSM9DS1 IMU.
 *
 * @note Requires the following libraries:
 * - ArduinoBLE
 * - Arduino_LSM9DS1
 * - Wire
 *
 * @version 1.0
 * @date 2025-10-22
 * @author Srikanth N
 */

#include <ArduinoBLE.h>        ///< Library for Bluetooth Low Energy functionality
#include <Wire.h>              ///< Library for I2C communication
#include <Arduino_LSM9DS1.h>   ///< Library for LSM9DS1 IMU (accelerometer, gyroscope, magnetometer)

/// @brief LED pin for up/down motion indication.
const int ledPin1 = 13;
/// @brief LED pin for left/right motion indication.
const int ledPin2 = 14;
/// @brief LED pin for connection and calibration status.
const int ledPin3 = 15;

/**
 * @brief Arduino setup function.
 *
 * Initializes LEDs, I2C communication, and the LSM9DS1 IMU sensor.
 * If sensor initialization fails, LED3 remains ON to indicate an error.
 */
void setup() {
  // Initialize LED pins
  pinMode(ledPin1, OUTPUT);
  pinMode(ledPin2, OUTPUT);
  pinMode(ledPin3, OUTPUT);

  // Initialize I2C communication
  Wire.begin();

  // Initialize LSM9DS1 sensor
  if (!IMU.begin()) {
    digitalWrite(ledPin3, HIGH); ///< Turn LED3 ON (red) if sensor fails to initialize
    while (1); ///< Halt execution if initialization fails
  }

  // Indicate successful BLE and IMU initialization
  digitalWrite(ledPin3, HIGH); ///< Briefly turn LED3 ON
  delay(500);
  digitalWrite(ledPin3, LOW);  ///< Turn LED3 OFF
}

/**
 * @brief Arduino main loop.
 *
 * Continuously reads accelerometer data from the IMU and activates LEDs
 * depending on detected motion direction:
 *  X-axis to Up/Down to LED1
 *  Y-axis to Left/Right to LED2
 * 
 * When no significant movement is detected, both LEDs remain OFF.
 */
void loop() {
  float ax, ay, az; ///< Variables to store accelerometer data

  // Read accelerometer data from the IMU
  if (IMU.accelerationAvailable()) {
    IMU.readAcceleration(ax, ay, az);

    // Check the accelerometer data for movement direction
    if (ax > 1.0 || ax < -1.0) {
      // Up/Down movement detected
      digitalWrite(ledPin1, HIGH); ///< Turn ON LED1 for Up/Down movement
      digitalWrite(ledPin2, LOW);  ///< Turn OFF LED2
    } 
    else if (ay > 1.0 || ay < -1.0) {
      // Left/Right movement detected
      digitalWrite(ledPin1, LOW);  ///< Turn OFF LED1
      digitalWrite(ledPin2, HIGH); ///< Turn ON LED2 for Left/Right movement
    } 
    else {
      // No significant movement detected
      digitalWrite(ledPin1, LOW);  ///< Turn OFF LED1
      digitalWrite(ledPin2, LOW);  ///< Turn OFF LED2
    }
  }
}
