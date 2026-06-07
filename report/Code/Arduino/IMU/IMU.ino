/**
 * @file IMU.ino
 * @brief Reads accelerometer and gyroscope data from the LSM6DSOX IMU on supported Arduino boards.
 *
 * This sketch initializes the onboard IMU sensor and continuously reads acceleration 
 * and gyroscope data, printing the values to the serial monitor every 500 milliseconds.
 *
 * The data can be used for motion detection, orientation sensing, or further 
 * sensor fusion algorithms such as a Kalman filter.
 *
 * @details
 * Hardware: Arduino Portenta H7, Arduino Nano 33 BLE, or any board with an LSM6DSOX IMU.
 *
 * @note Requires the Arduino_LSM6DSOX library.
 * @version 1.0
 * @date 2025-10-22
 * @author Srikanth N
 */

#include <Arduino_LSM6DSOX.h>  ///< Library for accessing the LSM6DSOX accelerometer and gyroscope

/// @brief Variables to store accelerometer data along the X, Y, and Z axes.
float Ax, Ay, Az;

/// @brief Variables to store gyroscope data along the X, Y, and Z axes.
float Gx, Gy, Gz;

/**
 * @brief Arduino setup function.
 *
 * Initializes serial communication and the IMU sensor. 
 * If initialization fails, the program halts and prints an error message.
 */
void setup() {
  Serial.begin(9600); ///< Initialize serial communication at 9600 baud

  while (!Serial); ///< Wait for the serial port to open (useful for USB boards)

  if (!IMU.begin()) {
    Serial.println("Failed to initialize IMU!");
    while (1); ///< Halt the program if IMU initialization fails
  }
  
  Serial.print("Accelerometer sample rate = ");
  Serial.print(IMU.accelerationSampleRate());
  Serial.println(" Hz");
  Serial.println();

  Serial.print("Gyroscope sample rate = ");  
  Serial.print(IMU.gyroscopeSampleRate());
  Serial.println(" Hz");
  Serial.println();
}

/**
 * @brief Arduino main loop function.
 *
 * Continuously checks for available accelerometer and gyroscope data.
 * When new data is available, it is read and printed to the serial monitor.
 */
void loop() {
  if (IMU.accelerationAvailable()) {
    IMU.readAcceleration(Ax, Ay, Az); ///< Read accelerometer data

    Serial.println("Accelerometer data:");
    Serial.print(Ax);
    Serial.print('\t');
    Serial.print(Ay);
    Serial.print('\t');
    Serial.println(Az);
    Serial.println();
  }

  if (IMU.gyroscopeAvailable()) {
    IMU.readGyroscope(Gx, Gy, Gz); ///< Read gyroscope data

    Serial.println("Gyroscope data:");
    Serial.print(Gx);
    Serial.print('\t');
    Serial.print(Gy);
    Serial.print('\t');
    Serial.println(Gz);
    Serial.println();
  }

  delay(500); ///< Wait for 500 milliseconds before the next reading
}
