"""
@file networkManager.py
@brief Network Manager Module
@details Handles WiFi connectivity and Supabase database uploads.
         Manages network state, HTTP requests, and error handling.
"""

# ===================================
# networkManager.py
# Network Manager Module
# Handles WiFi and Supabase uploads
# ===================================

import network
import time
import gc
from config import wifiSsid, wifiPassword, wifiTimeout
from config import supabaseUrl, supabaseKey, tableName

# Import urequests
try:
    import urequests
    hasUrequests = True
except:
    print("ERROR: urequests not found!")
    hasUrequests = False

class NetworkManager:
    """
    @brief Manager for network operations
    @details Handles WiFi connection, connectivity status, and Supabase uploads
             with error handling and memory management
    """
    
    def __init__(self):
        """
        @brief Initialize network manager
        @details Sets up WiFi interface and initializes tracking variables
        """
        self.wlan = network.WLAN(network.STA_IF)  # Create WLAN interface in station mode
        self.wlan.active(True)  # Activate the interface
        self.cameraIp = "offline"  # Current IP address (or "offline")
        self.scanCount = 0  # Total successful scans uploaded

    def connectWifi(self, led_controller=None):
        """
        @brief Connect to WiFi network with optional LED blinking
        @details Attempts to connect to configured WiFi network with timeout.
                 Optionally provides visual feedback via LED controller.
        @param led_controller Optional LedController instance for visual feedback
        @return True if connection successful, False otherwise
        """
        print("Connecting to WiFi...")
        print("SSID:", wifiSsid)

        try:
            # Attempt WiFi connection
            self.wlan.connect(wifiSsid, wifiPassword)
        except Exception as e:
            print("Error connecting:", str(e))
            return False

        timeout = wifiTimeout
        
        # Wait for connection with timeout
        while not self.wlan.isconnected() and timeout > 0:
            print("WiFi... {} seconds remaining".format(timeout))

            # Blink blue LED if controller provided
            if led_controller:
                led_controller.connecting()
            else:
                time.sleep(1)

            timeout -= 1

        # Check final connection status
        if self.wlan.isconnected():
            # Connection successful - store IP address
            self.cameraIp = self.wlan.ifconfig()[0]
            print("WiFi OK! IP:", self.cameraIp)
            return True
        else:
            # Connection failed
            print("WiFi FAILED - Timeout")
            self.cameraIp = "offline"
            return False

    def isConnected(self):
        """
        @brief Check if WiFi is connected
        @return True if connected, False otherwise
        """
        return self.wlan.isconnected()

    def uploadToSupabase(self, data):
        """
        @brief Upload scan data to Supabase
        @details Sends QR scan data to Supabase REST API via HTTP POST.
                 Handles authentication, JSON formatting, and error responses.
        @param data Dictionary containing scan data to upload
        @return True if upload successful, False otherwise
        """
        # Check WiFi connection
        if not self.isConnected():
            print("  → WiFi not connected")
            return False

        # Check if urequests is available
        if not hasUrequests:
            print("  → ERROR: urequests required")
            return False

        try:
            # Run garbage collection before upload to free memory
            gc.collect()
            print("  → Sending to Supabase...")

            # Construct Supabase REST API URL
            url = "https://{}/rest/v1/{}".format(supabaseUrl, tableName)
            
            # Set required headers for Supabase authentication
            headers = {
                "apikey": supabaseKey,
                "Authorization": "Bearer {}".format(supabaseKey),
                "Content-Type": "application/json",
                "Prefer": "return=minimal"  # Don't return created row (saves bandwidth)
            }

            # Send POST request with JSON data
            response = urequests.post(url, json=[data], headers=headers)
            print("  → Status:", response.status_code)

            # Check if status code indicates success
            success = response.status_code in [200, 201, 204]

            if not success:
                # Print error response (truncated to 200 chars)
                try:
                    print("  → Error:", response.text[:200])
                except:
                    pass
            else:
                # Increment successful scan counter
                self.scanCount += 1

            # Close response to free resources
            response.close()
            return success

        except Exception as e:
            # Handle any upload errors (truncated to 80 chars)
            print("  → Error:", str(e)[:80])
            return False
        finally:
            # Always run garbage collection after upload
            gc.collect()

    def getScanCount(self):
        """
        @brief Get total number of successful scans
        @return Integer count of successfully uploaded scans
        """
        return self.scanCount

    def getCameraIp(self):
        """
        @brief Get camera IP address
        @return String containing IP address or "offline" if not connected
        """
        return self.cameraIp
