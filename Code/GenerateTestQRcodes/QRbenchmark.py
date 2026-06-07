"""
@file QRbenchmark.py
@brief QR Code Benchmark Script
@details Tests pyzbar, qreader, and OpenCV on generated QR codes.
         Uploads results to Supabase for comparison and analysis.
"""

"""
QR Code Benchmark Script
Tests pyzbar, qreader, and OpenCV on generated QR codes
Uploads results to Supabase for comparison
"""

import os
import time
import cv2
from pathlib import Path

# QR Libraries - Try to import each with error handling
try:
    from pyzbar import pyzbar
    hasPyzbar = True
except ImportError as e:
    hasPyzbar = False
    print(f"⚠️ pyzbar not installed: {e}")

try:
    from qreader import QReader
    hasQreader = True
except ImportError as e:
    hasQreader = False
    print(f"⚠️ qreader not installed: {e}")

# Supabase upload capability
try:
    import requests
    hasRequests = True
except ImportError:
    hasRequests = False
    print("❌ requests library required for Supabase")

# Supabase configuration
#supabaseUrl = "bcdctihbesxfyhyegwye.supabase.co"
#supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJjZGN0aWhiZXN4ZnloeWVnd3llIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjAzNzYxMjYsImV4cCI6MjA3NTk1MjEyNn0.5lqydQX-jBNsT23KnY7AmJAkVQSxWJnYaEuhWkmtDIM"
#tableName = "qrcodes"
supabaseUrl = "zqgbeykfgfuxviyiwqbk.supabase.co"  # NEW Supabase project URL
supabaseKey = "sb_publishable_ZMEOi8Lk_GNFVtdT8Ssnsg_5Dc5UPxT"  # NEW Supabase secret key
tableName = "qrscans"  # Database table name for scan data

class QrBenchmark:
    """
    @brief QR code benchmark testing class
    @details Compares performance of pyzbar, qreader, and OpenCV libraries
             for QR code detection and decoding
    """
    
    def __init__(self):
        """
        @brief Initialize benchmark with available QR libraries
        """
        self.qreaderInstance = QReader() if hasQreader else None
        self.opencvDetector = cv2.QRCodeDetector()
        self.results = []
        
    def decodeWithPyzbar(self, imgPath):
        """
        @brief Decode using pyzbar
        @param imgPath Path to image file
        @return Tuple of (decoded payload string or None, decode time in ms)
        """
        if not hasPyzbar:
            return None, 0
        
        # Read image
        img = cv2.imread(str(imgPath))
        
        # Time the decoding operation
        startTime = time.time()
        decoded = pyzbar.decode(img)
        decodeTime = int((time.time() - startTime) * 1000)
        
        # Extract payload if QR found
        if decoded:
            return decoded[0].data.decode('utf-8'), decodeTime
        return None, decodeTime
    
    def decodeWithQreader(self, imgPath):
        """
        @brief Decode using qreader (detection + decoding)
        @param imgPath Path to image file
        @return Tuple of (decoded payload string or None, decode time in ms)
        """
        if not hasQreader:
            return None, 0
        
        # Read image
        img = cv2.imread(str(imgPath))
        
        # Time entire detect_and_decode call
        startTime = time.time()
        result = self.qreaderInstance.detect_and_decode(image=img)
        decodeTime = int((time.time() - startTime) * 1000)
        
        # Extract payload from result
        if result:
            # qreader returns tuple or list, extract first element
            if isinstance(result, (list, tuple)) and len(result) > 0:
                payload = result[0]
            else:
                payload = result
            return payload, decodeTime
        return None, decodeTime
    
    def decodeWithOpencv(self, imgPath):
        """
        @brief Decode using OpenCV
        @param imgPath Path to image file
        @return Tuple of (decoded payload string or None, decode time in ms)
        """
        # Read image
        img = cv2.imread(str(imgPath))
        
        # Time the detection and decoding
        startTime = time.time()
        data, points, _ = self.opencvDetector.detectAndDecode(img)
        decodeTime = int((time.time() - startTime) * 1000)
        
        # Return payload if found
        if data:
            return data, decodeTime
        return None, decodeTime
    
    def extractMetadataFromPayload(self, payload):
        """
        @brief Extract version and ECC from payload like 'V01L:AAA...'
        @details Parses embedded metadata from test QR code payloads
        @param payload QR code payload string
        @return Tuple of (version number, ECC level character) or (None, None) if parsing fails
        """
        try:
            # Validate payload exists
            if payload and len(payload) > 0:
                # Format: V01L:AAA... or V01-ECCL:AAA...
                if payload.startswith('V'):
                    # Try format V01L: (compact)
                    if len(payload) >= 4 and payload[3] in 'LMQH':
                        versionStr = payload[1:3]
                        eccLevel = payload[3]
                        version = int(versionStr)
                        return version, eccLevel
                    # Try format V01-ECCL: (verbose)
                    elif '-ECC' in payload:
                        parts = payload.split('-ECC')
                        versionStr = parts[0][1:]  # Remove 'V'
                        eccLevel = parts[1][0]     # First char after ECC
                        version = int(versionStr)
                        return version, eccLevel
        except Exception as e:
            print(f"    ⚠️ Metadata parse error: {e} | Payload: {payload[:20]}...")
        return None, None
    
    def uploadToSupabase(self, data):
        """
        @brief Upload scan result to Supabase
        @param data Dictionary containing scan data
        @return True if upload successful, False otherwise
        """
        if not hasRequests:
            print("  ❌ requests not available")
            return False
        
        # Construct API endpoint
        url = f"https://{supabaseUrl}/rest/v1/{tableName}"
        headers = {
            "apikey": supabaseKey,
            "Authorization": f"Bearer {supabaseKey}",
            "Content-Type": "application/json",
            "Prefer": "return=minimal"
        }
        
        try:
            # Send POST request
            response = requests.post(url, json=[data], headers=headers)
            
            # Check success
            if response.status_code in [200, 201, 204]:
                return True
            else:
                print(f"  ❌ Upload failed: {response.status_code}")
                print(f"     {response.text[:200]}")
                return False
        except Exception as e:
            print(f"  ❌ Upload error: {e}")
            return False
    
    def processImage(self, imgPath):
        """
        @brief Process single image with all 3 libraries
        @details Tests pyzbar, qreader, and OpenCV, then uploads successful results
        @param imgPath Path object pointing to image file
        """
        filename = imgPath.name
        print(f"\n📄 {filename}")
        
        # Store successful library results
        libraries = []
        
        # 1. Test pyzbar
        if hasPyzbar:
            payload, decodeTime = self.decodeWithPyzbar(imgPath)
            if payload:
                libraries.append(('pyzbar', payload, 0, decodeTime))
                print(f"  ✓ pyzbar: {decodeTime}ms")
            else:
                print(f"  ✗ pyzbar: failed ({decodeTime}ms)")
        
        # 2. Test qreader
        if hasQreader:
            payload, decodeTime = self.decodeWithQreader(imgPath)
            if payload:
                libraries.append(('qreader', payload, 0, decodeTime))
                print(f"  ✓ qreader: {decodeTime}ms")
            else:
                print(f"  ✗ qreader: failed ({decodeTime}ms)")
        
        # 3. Test OpenCV
        payload, decodeTime = self.decodeWithOpencv(imgPath)
        if payload:
            libraries.append(('opencv', payload, 0, decodeTime))
            print(f"  ✓ opencv: {decodeTime}ms")
        else:
            print(f"  ✗ opencv: failed ({decodeTime}ms)")
        
        # Upload successful decodes to Supabase
        for libName, payload, detectionTime, decodeTime in libraries:
            # Extract version and ECC from payload
            version, eccLevel = self.extractMetadataFromPayload(payload)
            
            # Prepare scan data for upload
            scanData = {
                "qr_payload": payload,
                "decode_method": libName,
                "camera_ip": None,
                "camera_fps": None,
                "qr_region_x": None,
                "qr_region_y": None,
                "qr_region_width": None,
                "qr_region_height": None,
                "qr_version": version,
                "qr_ecc_level": eccLevel,
                "cnn_enabled": False,
                "cnn_detection_time_ms": detectionTime,
                "qr_decoding_time_ms": decodeTime
            }
            
            # Upload to database
            if self.uploadToSupabase(scanData):
                print(f"    → Uploaded to Supabase")
            else:
                print(f"    → Upload failed")
    
    def scanFolder(self, folderPath):
        """
        @brief Scan all QR images in folder
        @details Recursively finds all PNG images and processes each one
        @param folderPath Path to folder containing QR code images
        """
        folder = Path(folderPath)
        
        # Validate folder exists
        if not folder.exists():
            print(f"❌ Folder not found: {folderPath}")
            return
        
        # Find all PNG images recursively
        images = list(folder.rglob("*.png"))
        
        if not images:
            print(f"❌ No PNG images found in {folderPath}")
            return
        
        # Print benchmark header
        print(f"\n{'='*60}")
        print(f"QR Code Benchmark")
        print(f"{'='*60}")
        print(f"Images found: {len(images)}")
        print(f"Libraries: ", end="")
        if hasPyzbar: print("pyzbar ", end="")
        if hasQreader: print("qreader ", end="")
        print("opencv")
        print(f"{'='*60}")
        
        # Process each image
        for imgPath in sorted(images):
            self.processImage(imgPath)
        
        # Print summary
        print(f"\n{'='*60}")
        print(f"✓ Completed benchmark of {len(images)} images")
        print(f"{'='*60}")

def main():
    """
    @brief Main entry point for benchmark script
    @details Checks requirements, gets folder path, and runs benchmark
    """
    # Check requirements
    if not hasRequests:
        print("❌ Install: pip install requests")
        return
    
    if not hasPyzbar and not hasQreader:
        print("❌ Install at least one: pip install pyzbar qreader")
        return
    
    # Get folder path from user
    defaultPath = "qr-test-codes"
    folderPath = input(f"\nQR codes folder path (default: {defaultPath}): ").strip()
    if not folderPath:
        folderPath = defaultPath
    
    # Run benchmark
    benchmark = QrBenchmark()
    benchmark.scanFolder(folderPath)

if __name__ == "__main__":
    main()
