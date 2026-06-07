/**
 * @file WireEx.ino
 * @brief Example code for initializing and reading data from the LSM9DS1 IMU using I2C (Wire library).
 *
 * This sketch demonstrates low-level I2C communication with the LSM9DS1 sensor, 
 * which includes both a magnetometer and a combined accelerometer-gyroscope module.
 *
 * It initializes both components of the sensor using their I2C addresses and 
 * provides a simple framework for reading data registers.
 *
 * @details
 * Hardware: LSM9DS1 IMU sensor (e.g., Arduino Nano 33 BLE Sense, or external module)  
 * Communication: I2C protocol via the Wire library
 *
 * @note The register configurations shown here are simplified and should be adapted 
 * based on your specific application or desired data rates.
 *
 * @version 1.0
 * @date 2025-10-22
 * @author Srikanth N
 */

#include <Wire.h>  ///< Include the Wire library for I2C communication

/// @brief I2C address of the LSM9DS1 magnetometer module.
#define LSM9DS1_M_ADDR 0x1E

/// @brief I2C address of the LSM9DS1 accelerometer-gyroscope module.
#define LSM9DS1_AG_ADDR 0x6B

/**
 * @brief Arduino setup function.
 *
 * Initializes serial communication for debugging, starts I2C communication,
 * and calls the sensor initialization routine.
 */
void setup() {
    Serial.begin(9600);  ///< Initialize serial communication at 9600 baud
    Wire.begin();        ///< Initialize I2C communication

    // Initialize both magnetometer and accelerometer/gyroscope modules
    initLSM9DS1();
}

/**
 * @brief Arduino main loop function.
 *
 * Continuously reads data from the LSM9DS1 sensor once per second.
 */
void loop() {
    readLSM9DS1();  ///< Read sensor data and output to serial monitor
    delay(1000);    ///< Wait 1 second between readings
}

/**
 * @brief Initializes the LSM9DS1 IMU modules (magnetometer and accelerometer/gyroscope).
 *
 * Configures the control registers of both sensor modules to enable continuous
 * measurement modes at basic operating frequencies.
 */
void initLSM9DS1() {
    // Initialize magnetometer module
    Wire.beginTransmission(LSM9DS1_M_ADDR);
    Wire.write(0x20);  ///< Control register address for magnetometer
    Wire.write(0x1C);  ///< Activate continuous mode at 10 Hz
    Wire.endTransmission();

    // Initialize accelerometer-gyroscope module
    Wire.beginTransmission(LSM9DS1_AG_ADDR);
    Wire.write(0x10);  ///< Control register for gyroscope
    Wire.write(0x38);  ///< Enable continuous mode (basic configuration)
    Wire.endTransmission();

    Serial.println("LSM9DS1 initialized successfully.");
}

/**
 * @brief Reads sensor data from the LSM9DS1 and prints raw values to the serial monitor.
 *
 * @details This function demonstrates how to read data registers over I2C.
 * Modify the register addresses based on which sensor outputs are required
 * (e.g., accelerometer, gyroscope, or magnetometer).
 */
void readLSM9DS1() {
    int16_t magX, magY, magZ;  ///< Magnetometer readings
    int16_t accX, accY, accZ;  ///< Accelerometer readings

    // --- Read Magnetometer Data ---
    Wire.beginTransmission(LSM9DS1_M_ADDR);
    Wire.write(0x28);  ///< Starting address of magnetometer output registers
    Wire.endTransmission(false);
    Wire.requestFrom(LSM9DS1_M_ADDR, 6);  ///< Request 6 bytes (X, Y, Z axes)

    if (Wire.available() == 6) {
        magX = (Wire.read() | (Wire.read() << 8));
        magY = (Wire.read() | (Wire.read() << 8));
        magZ = (Wire.read() | (Wire.read() << 8));
    }

    // --- Read Accelerometer Data ---
    Wire.beginTransmission(LSM9DS1_AG_ADDR);
    Wire.write(0x28);  ///< Starting address of accelerometer output registers
    Wire.endTransmission(false);
    Wire.requestFrom(LSM9DS1_AG_ADDR, 6);  ///< Request 6 bytes (X, Y, Z axes)

    if (Wire.available() == 6) {
        accX = (Wire.read() | (Wire.read() << 8));
        accY = (Wire.read() | (Wire.read() << 8));
        accZ = (Wire.read() | (Wire.read() << 8));
    }

    // --- Print data to Serial Monitor ---
    Serial.println("LSM9DS1 Sensor Readings:");
    Serial.print("Magnetometer (X, Y, Z): ");
    Serial.print(magX); Serial.print(", ");
    Serial.print(magY); Serial.print(", ");
    Serial.println(magZ);

    Serial.print("Accelerometer (X, Y, Z): ");
    Serial.print(accX); Serial.print(", ");
    Serial.print(accY); Serial.print(", ");
    Serial.println(accZ);
    Serial.println();
}
