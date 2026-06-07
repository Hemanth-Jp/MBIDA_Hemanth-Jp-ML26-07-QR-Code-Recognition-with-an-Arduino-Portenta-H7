## @file Blink.py
#  @brief This script cycles through the built-in red, green, and blue LEDs on a Pyboard.
#  
#  The program continuously turns each LED on for 1 second, then off for 1 second,
#  creating a repeating LED light pattern. It demonstrates basic control of the Pyboard's
#  built-in LEDs using the pyb module.
#
#  @note Requires MicroPython running on a Pyboard device.
#  @date 2025-10-22
#  @version 1.0
#  @author Srikanth N

import pyb  # Pyboard hardware control library

## @var redLED
#  @brief Built-in red LED object (LED 1)
redLED = pyb.LED(1)

## @var greenLED
#  @brief Built-in green LED object (LED 2)
greenLED = pyb.LED(2)

## @var blueLED
#  @brief Built-in blue LED object (LED 3)
blueLED = pyb.LED(3)

## @brief Continuously cycles through the red, green, and blue LEDs.
#  Turns each LED on for 1 second, then off for 1 second, in an infinite loop.
while True:
    # Turn on the red LED
    redLED.on()
    pyb.delay(1000)  # Wait for 1 second
    # Turn off the red LED
    redLED.off()
    pyb.delay(1000)

    # Turn on the green LED
    greenLED.on()
    pyb.delay(1000)
    # Turn off the green LED
    greenLED.off()
    pyb.delay(1000)

    # Turn on the blue LED
    blueLED.on()
    pyb.delay(1000)
    # Turn off the blue LED
    blueLED.off()
    pyb.delay(1000)
