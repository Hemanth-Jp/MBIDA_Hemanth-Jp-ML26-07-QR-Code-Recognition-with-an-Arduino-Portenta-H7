"""
@file ledController.py
@brief LED Controller Module
@details Handles all LED visual feedback for system states including
         WiFi connection, scanning readiness, upload status, and errors.
         Uses RGB LED combinations to indicate different states.
"""

# ===================================
# ledController.py
# LED Controller Module
# Handles all LED visual feedback
# ===================================

from pyb import LED
import time
from config import ledRedPin, ledGreenPin, ledBluePin

class LedController:
    """
    @brief Controller for RGB LED visual feedback
    @details Manages LED states to provide visual indication of system status
             including WiFi connection, scanning states, and error conditions
    """
    
    def __init__(self):
        """
        @brief Initialize LED controller
        @details Sets up LED pins and ensures all LEDs start in off state
        """
        self.ledRed = LED(ledRedPin)
        self.ledGreen = LED(ledGreenPin)
        self.ledBlue = LED(ledBluePin)
        self.turnOffAll()

    def turnOffAll(self):
        """
        @brief Turn off all LEDs
        @details Ensures all three LED channels (red, green, blue) are disabled
        """
        self.ledRed.off()
        self.ledGreen.off()
        self.ledBlue.off()

    def connecting(self):
        """
        @brief Blue blinking - WiFi connecting
        @details Indicates WiFi connection attempt in progress
                 Blinks blue LED with 200ms on/off cycle
        """
        self.turnOffAll()
        self.ledBlue.on()
        time.sleep_ms(200)
        self.ledBlue.off()
        time.sleep_ms(200)

    def ready(self):
        """
        @brief Green solid - Ready to scan
        @details Indicates system is ready and waiting for QR codes
        """
        self.turnOffAll()
        self.ledGreen.on()

    def uploading(self):
        """
        @brief White solid - Uploading (Red + Green + Blue)
        @details Indicates data is being uploaded to Supabase
                 Creates white by combining all three LEDs
        """
        self.turnOffAll()
        self.ledRed.on()
        self.ledGreen.on()
        self.ledBlue.on()

    def locked(self):
        """
        @brief Cyan solid - Locked for 6 seconds (Green + Blue)
        @details Indicates system is in lockout period after successful scan
                 Creates cyan by combining green and blue LEDs
        """
        self.turnOffAll()
        self.ledGreen.on()
        self.ledBlue.on()

    def error(self, blinkCount=3):
        """
        @brief Red blinking - Upload/code error
        @details Indicates an error occurred during upload or QR processing
        @param blinkCount Number of times to blink (default: 3)
        """
        for i in range(blinkCount):
            self.turnOffAll()
            self.ledRed.on()
            time.sleep_ms(150)
            self.turnOffAll()
            time.sleep_ms(150)

    def wifiError(self, blinkCount=10):
        """
        @brief Blue fast blink - WiFi connection failed
        @details Indicates WiFi connection could not be established
        @param blinkCount Number of times to blink (default: 10)
        """
        for i in range(blinkCount):
            self.turnOffAll()
            self.ledBlue.on()
            time.sleep_ms(100)
            self.ledBlue.off()
            time.sleep_ms(100)
