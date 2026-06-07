"""
@file main.py
@brief Main application entry point for QR scanner system
@details Initializes components, manages WiFi connection, handles main scanning loop,
         controls LED feedback, and manages upload lockout period
"""

import time
from binaryCnnScanner import BinaryCnnScanner
from networkManager import NetworkManager
from ledController import LedController
from config import lockoutPeriodMs, statusUpdateInterval, uploadIndicatorDelay

# === 1. Initialize Components ===
leds = LedController()  # LED feedback controller (initialize first)
scanner = BinaryCnnScanner(leds)  # QR scanner with optional CNN (pass LED controller)
net_manager = NetworkManager()  # WiFi and Supabase manager

# === 2. Connect WiFi (LED will blink throughout the process) ===
if net_manager.connectWifi(leds):
    # WiFi connection successful
    leds.ready()
else:
    # WiFi connection failed - enter permanent error state
    print("WiFi connection failed - System halted")
    
    # Turn off all LEDs first
    leds.turnOffAll()
    
    # Turn on Red + Blue for permanent purple (error state)
    leds.ledRed.on()
    leds.ledBlue.on()
    
    while True:
        # System halted - stay in error state forever
        time.sleep(1)

# === 3. Main Loop Variables ===
last_upload_time = 0  # Timestamp of last successful upload
frame_count = 0  # Frame counter for status updates

# === 4. Main Scanning Loop ===
while True:
    # Capture new frame
    img = scanner.captureImage()
    frame_count += 1

    # Check if we are in lockout period
    current_time = time.ticks_ms()
    if (current_time - last_upload_time) < lockoutPeriodMs:
        # Still in lockout - show cyan LED and skip detection
        leds.locked()
        continue  # Skip detection during lockout
    else:
        # Lockout ended - ready to scan again
        leds.ready()

    # Attempt QR Detection
    code = scanner.detectQr(img)

    if code:
        # QR code found!
        scanner.drawQrVisual(img, code)  # Draw rectangle on display
        print("QR Found:", code.payload())

        # Format and Upload
        leds.uploading()  # Show white LED during upload
        data = scanner.prepareScanData(code, net_manager.getCameraIp())

        # Attempt upload to Supabase
        if net_manager.uploadToSupabase(data):
            print("Upload Success!")
            last_upload_time = time.ticks_ms()  # Record upload time for lockout
            time.sleep_ms(uploadIndicatorDelay)  # Keep yellow LED visible
        else:
            # Upload failed - show error LED
            leds.error()

    # Print Status occasionally (every N frames)
    if frame_count % statusUpdateInterval == 0:
        print("FPS:", scanner.getFps(), " | WiFi:", net_manager.isConnected())
