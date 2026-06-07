"""
Ultra Simple Portenta H7 Test
Just initialize and verify - no saving
"""

import sensor
import time
import network
from pyb import LED

# UPDATE THESE
WIFI_SSID = "FRITZ!Box 6660 Cable HN"
WIFI_PASSWORD = "16239810896754561797"

print("\n=== HARDWARE TEST ===\n")

# 1. LED TEST
print("1. LED...")
led_r = LED(1)
led_g = LED(2)
led_b = LED(3)
led_r.on()
time.sleep_ms(300)
led_r.off()
led_g.on()
time.sleep_ms(300)
led_g.off()
print("   OK\n")

# 2. CAMERA TEST - just init
print("2. CAMERA...")
sensor.reset()
sensor.set_pixformat(sensor.GRAYSCALE)
sensor.set_framesize(sensor.QVGA)
sensor.skip_frames(time=500)
print("   OK\n")

# 3. WIFI TEST
print("3. WIFI...")
if WIFI_SSID != "YOUR_WIFI_NAME":
    wlan = network.WLAN(network.STA_IF)
    wlan.active(True)
    wlan.connect(WIFI_SSID, WIFI_PASSWORD)

    for i in range(10):
        if wlan.isconnected():
            print(f"   OK - {wlan.ifconfig()[0]}\n")
            break
        time.sleep(1)
    else:
        print("   FAILED\n")
else:
    print("   SKIPPED\n")

print("=== DONE ===")
