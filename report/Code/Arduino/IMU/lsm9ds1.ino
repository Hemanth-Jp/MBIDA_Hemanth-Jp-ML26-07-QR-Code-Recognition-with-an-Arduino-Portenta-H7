/**
 * @file lsm9ds1.ino
 * @brief Demonstrates initialization and data reading from the Adafruit LSM9DS1 9DOF IMU sensor.
 *
 * This sketch initializes the LSM9DS1 inertial measurement unit (IMU) over I2C
 * and continuously reads acceleration, gyroscope, and magnetometer data.
 * The sensor provides 9 degrees of freedom (9DOF) data used in orientation
 * and motion-sensing applications.
 *
 * @details
 * - Demonstrates configuration of accelerometer, gyroscope, and magnetometer ranges.
 * - Displays readings in real-world units:  
 *   - Acceleration (m/s^2)  
 *   - Magnetic field (10^-6 T)  
 *   - Angular velocity (rad/s)
 * - Compatible with both I2C and SPI communication modes.
 *
 * @note Requires the following libraries:
 * - Adafruit_LSM9DS1
 * - Adafruit_Sensor
 * - Wire
 * - SPI
 *
 * @hardware Arduino-compatible board with I2C/SPI support and an LSM9DS1 IMU sensor.
 * @version 1.0
 * @date 2025-10-22
 * @author Srikanth N
 */

#include <Wire.h>                ///< I2C communication library
#include <SPI.h>                 ///< SPI communication library
#include <Adafruit_LSM9DS1.h>    ///< Main IMU library for LSM9DS1
#include <Adafruit_Sensor.h>     ///< Unified sensor library (required by Adafruit sensors)

/// @brief Instantiate the LSM9DS1 IMU object using I2C communication.
Adafruit_LSM9DS1 lsm = Adafruit_LSM9DS1();

/// @brief SPI pin definitions (used for optional hardware SPI mode).
#define LSM9DS1_SCK   A5   ///< SPI clock pin
#define LSM9DS1_MISO  12   ///< SPI MISO pin
#define LSM9DS1_MOSI  A4   ///< SPI MOSI pin
#define LSM9DS1_XGCS  6    ///< Chip-select pin for accelerometer/gyroscope
#define LSM9DS1_MCS   5    ///< Chip-select pin for magnetometer

/**
 * @brief Configures accelerometer, magnetometer, and gyroscope parameters.
 *
 * Sets measurement ranges and output data rates for each sensor component.
 * This affects sensitivity, precision, and update frequency.
 *
 * @details
 * Default settings:
 * Accelerometer: +/- 2G range, 10 Hz data rate  
 * Magnetometer: +/- 4 gauss  
 * Gyroscope: +/- 245 degree/s
 */
void setupSensor()
{
  // 1.) Configure the accelerometer
  lsm.setupAccel(lsm.LSM9DS1_ACCELRANGE_2G, lsm.LSM9DS1_ACCELDATARATE_10HZ);
  // Alternative options (commented):
  // lsm.setupAccel(lsm.LSM9DS1_ACCELRANGE_4G, lsm.LSM9DS1_ACCELDATARATE_119HZ);
  // lsm.setupAccel(lsm.LSM9DS1_ACCELRANGE_8G, lsm.LSM9DS1_ACCELDATARATE_476HZ);
  // lsm.setupAccel(lsm.LSM9DS1_ACCELRANGE_16G, lsm.LSM9DS1_ACCELDATARATE_952HZ);

  // 2.) Configure the magnetometer
  lsm.setupMag(lsm.LSM9DS1_MAGGAIN_4GAUSS);
  // Alternative options:
  // lsm.setupMag(lsm.LSM9DS1_MAGGAIN_8GAUSS);
  // lsm.setupMag(lsm.LSM9DS1_MAGGAIN_12GAUSS);
  // lsm.setupMag(lsm.LSM9DS1_MAGGAIN_16GAUSS);

  // 3.) Configure the gyroscope
  lsm.setupGyro(lsm.LSM9DS1_GYROSCALE_245DPS);
  // Alternative options:
  // lsm.setupGyro(lsm.LSM9DS1_GYROSCALE_500DPS);
  // lsm.setupGyro(lsm.LSM9DS1_GYROSCALE_2000DPS);
}

/**
 * @brief Arduino setup function.
 *
 * Initializes serial communication, attempts to connect to the LSM9DS1 sensor,
 * and sets up the desired measurement ranges.
 * If initialization fails, the program halts with an error message.
 */
void setup() 
{
  Serial.begin(115200); ///< Start serial communication at 115200 baud
  while (!Serial) {
    delay(1); ///< Wait for the serial connection to open (for USB boards)
  }
  
  Serial.println("LSM9DS1 data read demo");

  // Attempt to initialize the sensor
  if (!lsm.begin())
  {
    Serial.println("Oops ... unable to initialize the LSM9DS1. Check your wiring!");
    while (1); ///< Halt if initialization fails
  }

  Serial.println("Found LSM9DS1 9DOF sensor");
  setupSensor(); ///< Apply sensor configuration
}

/**
 * @brief Arduino main loop function.
 *
 * Continuously reads sensor data from the accelerometer, magnetometer, and gyroscope,
 * and prints it to the Serial Monitor in physical units.
 */
void loop() 
{
  lsm.read(); ///< Trigger a new sensor read cycle

  // Define sensor event objects
  sensors_event_t a, m, g, temp;
  lsm.getEvent(&a, &m, &g, &temp); ///< Retrieve sensor data events

  // --- Accelerometer data ---
  Serial.print("Accel X: "); Serial.print(a.acceleration.x); Serial.print(" m/s^2");
  Serial.print("\tY: ");     Serial.print(a.acceleration.y); Serial.print(" m/s^2");
  Serial.print("\tZ: ");     Serial.print(a.acceleration.z); Serial.println(" m/s^2");

  // --- Magnetometer data ---
  Serial.print("Mag X: "); Serial.print(m.magnetic.x); Serial.print(" uT");
  Serial.print("\tY: ");   Serial.print(m.magnetic.y); Serial.print(" uT");
  Serial.print("\tZ: ");   Serial.print(m.magnetic.z); Serial.println(" uT");

  // --- Gyroscope data ---
  Serial.print("Gyro X: "); Serial.print(g.gyro.x); Serial.print(" rad/s");
  Serial.print("\tY: ");    Serial.print(g.gyro.y); Serial.print(" rad/s");
  Serial.print("\tZ: ");    Serial.print(g.gyro.z); Serial.println(" rad/s");

  Serial.println();
  delay(200); ///< Delay between readings (5 Hz sampling)
}
