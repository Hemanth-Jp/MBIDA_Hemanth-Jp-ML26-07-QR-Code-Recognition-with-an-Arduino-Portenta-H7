/**
 * @file gyrorotation.ino
 * @brief Detects rotational motion using the gyroscope of the LSM9DS1 IMU.
 *
 * This program initializes and calibrates the LSM9DS1 IMU, continuously reads
 * gyroscope data from the Z-axis, and estimates the rotation angle.
 * Based on the calculated angle, it prints rotation direction (left or right)
 * to the Serial Monitor.
 *
 * @details
 * - The gyroscope data (in degrees per second) is multiplied by a time factor (0.01)
 *   to estimate angular displacement. Adjust this factor according to the sampling rate
 *   and application needs.
 * - This example assumes SPI communication mode but can be adapted for I2C.
 *
 * @note Requires the Adafruit LSM9DS1 library or a compatible implementation.
 * @version 1.0
 * @date 2025-10-22
 * @author Srikanth N
 */

#include <Wire.h>     ///< Include for I2C communication support
#include <LSM9DS1.h>  ///< Library for LSM9DS1 IMU sensor

/// @brief SPI pin definition for serial clock.
#define LSM9DS1_SCK  13
/// @brief SPI pin definition for MISO.
#define LSM9DS1_MISO 12
/// @brief SPI pin definition for MOSI.
#define LSM9DS1_MOSI 11
/// @brief SPI chip select pin for accelerometer/gyroscope.
#define LSM9DS1_CS_AG 10
/// @brief SPI chip select pin for magnetometer.
#define LSM9DS1_CS_M 9

/// @brief LSM9DS1 IMU sensor object instance.
LSM9DS1 imu;

/**
 * @brief Arduino setup function.
 *
 * Initializes serial communication, sets up the LSM9DS1 sensor, and performs calibration.
 * If communication with the sensor fails, the program halts with an error message.
 */
void setup() {
  Serial.begin(9600); ///< Start serial communication at 9600 baud
  while (!Serial);    ///< Wait for serial port to be ready (for boards like Leonardo, Micro)

  // Initialize the LSM9DS1 sensor
  if (!imu.begin()) {
    Serial.println("Failed to communicate with LSM9DS1.");
    while (1); ///< Halt execution if initialization fails
  }

  // Perform gyroscope and accelerometer calibration
  imu.calibrate();

  Serial.println("LSM9DS1 initialized and calibrated successfully.");
}

/**
 * @brief Arduino main loop.
 *
 * Continuously reads gyroscope data from the Z-axis, converts it to angular velocity,
 * and estimates the rotational angle. Based on the angle threshold, it prints whether
 * the rotation is to the left or right.
 */
void loop() {
  // Read raw gyroscope data
  imu.readGyro();

  // Convert raw gyroscope Z-axis data to degrees per second
  float gyroZ = imu.calcGyro(imu.g.z);

  // Estimate angular displacement (adjust 0.01 based on sampling rate)
  float angle = gyroZ * 0.01;

  // Determine rotation direction and print results
  if (angle > 2) {
    Serial.println("Rotation vers la droite"); ///< "Rotation to the right"
    Serial.print("Angle: ");
    Serial.println(angle);
  } 
  else if (angle < -2) {
    Serial.println("Rotation vers la gauche"); ///< "Rotation to the left"
    Serial.print("Angle: ");
    Serial.println(angle);
  }

  delay(10); ///< Small delay to control loop frequency (~100 Hz)
}
