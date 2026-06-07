/**
 * @file KalmanFilter.ino
 * @brief Demonstrates the basic use of a Kalman filter for sensor data estimation on Arduino.
 *
 * This sketch shows a simple structure of how to apply a Kalman filter
 * to sensor data readings. The program initializes a Kalman filter, predicts
 * future states, updates estimates with new sensor measurements, and retrieves
 * the filtered output.
 *
 * It serves as a template for integrating Kalman filtering in projects such as:
 * - Sensor fusion (e.g., accelerometer + gyroscope)
 * - Position or velocity tracking
 * - Noise reduction in measurement data
 *
 * @note Requires the `Kalman` library for Arduino.
 * @version 1.0
 * @date 2025-10-22
 * @author Srikanth N
 */

#include <Kalman.h>  ///< Include the Kalman filter library

/// @brief Kalman filter object used for state estimation.
Kalman kalmanFilter;

/**
 * @brief Placeholder function for acquiring a sensor measurement.
 * 
 * In a real application, this function should read data from a sensor
 * such as an accelerometer, gyroscope, or distance sensor.
 *
 * @return A simulated sensor measurement as a double.
 */
double obtain_measurement() {
  // Example: replace this with a real sensor reading
  return analogRead(A0) * (5.0 / 1023.0);  ///< Convert analog input to voltage
}

/**
 * @brief Arduino setup function.
 *
 * Initializes the Kalman filter with appropriate parameters such as
 * process noise, measurement noise, and estimation error.
 * These parameters must be tuned according to the specific system
 * and sensor characteristics.
 */
void setup() {
  Serial.begin(9600); ///< Initialize serial communication

  // Initialize the Kalman filter
  // Example parameters: (processNoise, measurementNoise, estimationError)
  kalmanFilter.init(0.1, 0.1, 0.01);

  Serial.println("Kalman filter initialized.");
}

/**
 * @brief Arduino main loop.
 *
 * Repeatedly obtains new sensor measurements, performs a prediction
 * and update step using the Kalman filter, and prints the filtered
 * estimate to the serial monitor.
 */
void loop() {
  // Get the current sensor measurement
  double measurement = obtain_measurement();

  // Predict the future state based on the system model
  kalmanFilter.predict();

  // Update the state estimate based on the new measurement
  kalmanFilter.update(measurement);

  // Retrieve the current state estimation
  double estimation = kalmanFilter.getEstimation();

  // Print the raw and filtered data for comparison
  Serial.print("Measurement: ");
  Serial.print(measurement);
  Serial.print("\t Estimation: ");
  Serial.println(estimation);

  delay(200); ///< Wait briefly before next iteration
}
