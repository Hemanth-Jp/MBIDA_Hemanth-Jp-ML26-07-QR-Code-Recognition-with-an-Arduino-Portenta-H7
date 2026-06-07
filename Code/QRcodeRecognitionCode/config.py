"""
@file config.py
@brief Configuration module for QR scanner system
@details Centralized configuration for WiFi, CNN, Supabase, camera settings,
         system behavior, and LED pins. All settings in one place.
"""

# ===================================
# config.py
# Configuration Module
# All settings in one place
# ===================================

# === WIFI CONFIGURATION ===
# Alternative SSID: "KBWIOMHP"
# Alternative password: "16239810896754561797"
wifiSsid = "FRITZ!Box 6660 Cable HN"  # WiFi network name
wifiPassword = "16239810896754561797"  # WiFi network password
#wifiSsid = "iPhone16e"  # WiFi network name
#wifiPassword = "12mini139"  # WiFi network password
wifiTimeout = 30  # Connection timeout in seconds

# === CNN CONFIGURATION ===
cnnEnabled = True  # Set to False to disable CNN pre-filtering
cnnThreshold = 0.9  # Confidence threshold for CNN detection (0.0-1.0)

# === SUPABASE CONFIGURATION ===
supabaseUrl = "zqgbeykfgfuxviyiwqbk.supabase.co"  # Supabase project URL
# Alternative key (anon): "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
supabaseKey = "sb_publishable_ZMEOi8Lk_GNFVtdT8Ssnsg_5Dc5UPxT"  # Supabase secret key
tableName = "qrscans"  # Database table name for scan data

# === CAMERA CONFIGURATION ===
cameraPixformat = "GRAYSCALE"  # Pixel format: "GRAYSCALE" or "RGB565"
cameraFramesize = "QVGA"  # Frame size: "QVGA" (320x240)
cameraSkipFrames = 2000  # Milliseconds to skip at startup for sensor stabilization
cameraAutoGain = False  # Automatic gain control (False for consistent lighting)
cameraLensCorrection = 1.8  # Lens distortion correction strength

# === SYSTEM CONFIGURATION ===
lockoutPeriodMs = 6000  # 6 seconds - Cooldown after successful scan (Cyan LED during lockout)
statusUpdateInterval = 30  # Print status every N frames
uploadIndicatorDelay = 2000  # Milliseconds - Duration white LED shows during upload

# === LED PIN CONFIGURATION ===
ledRedPin = 1  # GPIO pin for red LED
ledGreenPin = 2  # GPIO pin for green LED
ledBluePin = 3  # GPIO pin for blue LED

# LED Status Indicators:
# - Green solid: Ready to scan
# - Blue blinking: WiFi connecting
# - White (Red + Green + Blue): Uploading to Supabase
# - Cyan (Green + Blue): Lockout period after successful scan
# - Red blinking: Upload error (recoverable)
# 
# LED Error States (System Halts):
# - Purple (Red + Blue): WiFi connection failed - system halted
# - Yellow (Red + Green): CNN model load failed (when cnnEnabled=True) - system halted
