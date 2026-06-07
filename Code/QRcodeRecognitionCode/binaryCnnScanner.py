"""
@file binaryCnnScanner.py
@brief Binary CNN-based QR code scanner for OpenMV
@details Updated for OpenMV v4.7.0 (ml module). Provides QR code detection
         with optional CNN pre-filtering for improved performance.
"""

# ===================================
# binaryCnnScanner.py
# Updated for OpenMV v4.7.0 (ml module)
# ===================================

import sensor
import time
import os

# Recent firmware uses 'ml' instead of 'tf'
try:
    import ml
    USING_ML = True
except ImportError:
    import tf as ml
    USING_ML = False

from config import cameraPixformat, cameraFramesize, cameraSkipFrames
from config import cameraAutoGain, cameraLensCorrection, cnnEnabled, cnnThreshold

class BinaryCnnScanner:
    """
    @brief QR code scanner with optional CNN pre-filtering
    @details Manages camera initialization, CNN model loading, and QR code detection
             with performance metrics tracking
    """
    
    def __init__(self, led_controller=None):
        """
        @brief Initialize the binary CNN scanner
        @details Sets up camera, loads CNN model if enabled, and initializes
                 performance tracking variables. Halts system if CNN is required but fails to load.
        @param led_controller Optional LED controller for error indication
        """
        self.clock = time.clock()
        self.setupCamera()
        self.use_cnn = cnnEnabled  # Load from config
        self.net = None
        self.model_path = "qrClassifier.tflite"

        # Timing tracking
        self.last_detection_time_ms = 0
        self.last_decoding_time_ms = 0

        # Only try to load CNN if enabled in config
        if self.use_cnn:
            try:
                # Check if model file exists
                os.stat(self.model_path)
                # In v4.7.0, you directly create a Model object
                self.net = ml.Model(self.model_path)
                self.use_cnn = True
                print("✓ CNN model loaded via ml.Model")
            except Exception as e:
                # CNN is required but failed to load - HALT SYSTEM
                print("❌ CNN Initialization failed:", e)
                print("CNN is enabled in config but model failed to load - System halted")
                
                # Show distinctive error LED pattern (Red + Green = Yellow for CNN error)
                if led_controller:
                    led_controller.turnOffAll()
                    led_controller.ledRed.on()
                    led_controller.ledGreen.on()
                
                # Halt forever
                while True:
                    time.sleep(1)
        else:
            print("ℹ CNN disabled via config")

        self.cnn_threshold = cnnThreshold  # Load from config
        
        # Performance metrics
        self.cnn_checks = 0
        self.cnn_positives = 0
        self.decode_attempts = 0
        self.successful_decodes = 0

    def setupCamera(self):
        """
        @brief Configure camera sensor settings
        @details Sets pixel format, frame size, auto-gain, and skip frames
                 according to configuration parameters
        """
        sensor.reset()
        
        # Set pixel format based on config
        if cameraPixformat == "GRAYSCALE":
            sensor.set_pixformat(sensor.GRAYSCALE)
        else:
            sensor.set_pixformat(sensor.RGB565)

        # Set frame size based on config
        if cameraFramesize == "QVGA":
            sensor.set_framesize(sensor.QVGA)

        # Skip initial frames to allow sensor to stabilize
        sensor.skip_frames(time=cameraSkipFrames)
        sensor.set_auto_gain(cameraAutoGain)
        print("Camera initialized")

    def captureImage(self):
        """
        @brief Capture an image from the camera
        @details Takes a snapshot and applies lens correction
        @return Captured and corrected image object
        """
        self.clock.tick()  # Update FPS counter
        img = sensor.snapshot()
        img.lens_corr(cameraLensCorrection)  # Apply lens correction
        return img
        
################################################################################
    def detectQr(self, img):
        """
        @brief Detect QR code in image with optional CNN pre-filtering
        @details If CNN is enabled, first checks if image likely contains a QR code
                 before attempting expensive QR decoding. Tracks timing metrics.
        @param img Image object to scan for QR codes
        @return QR code object if found, None otherwise
        """
        self.cnn_checks += 1
        self.last_detection_time_ms = 0
        self.last_decoding_time_ms = 0

        # CNN pre-filtering stage
        if self.use_cnn and self.net:
            try:
                # Extract center 96x96 for CNN
                x_offset = (320 - 96) // 2  # 112
                y_offset = (240 - 96) // 2  # 72
                cnn_img = img.copy(roi=(x_offset, y_offset, 96, 96))

                # Measure CNN inference time
                cnn_start = time.ticks_ms()
                outputs = self.net.predict([cnn_img])
                self.last_detection_time_ms = time.ticks_diff(time.ticks_ms(), cnn_start)

                predictions = outputs[0].flatten()

                # OpenMV already dequantizes! Use raw value directly
                confidence = float(predictions[0])

                # Debug output every 30 frames
                if self.cnn_checks % 30 == 0:
                    print(f"CNN confidence: {confidence:.3f} (threshold: {self.cnn_threshold})")
                    print(f"  CNN time: {self.last_detection_time_ms}ms")

                # Reject if confidence below threshold
                if confidence < self.cnn_threshold:
                    if self.cnn_checks % 30 == 0:
                        print("  → CNN rejected (below threshold)")
                    return None

                self.cnn_positives += 1
                if self.cnn_checks % 30 == 0:
                    print("  → CNN accepted!")

            except Exception as e:
                # Only print error on first check to avoid spam
                if self.cnn_checks == 1:
                    print("CNN Error:", e)
        else:
            # CNN disabled - detection time is 0
            self.last_detection_time_ms = 0

        # QR decoding stage
        self.decode_attempts += 1
        decode_start = time.ticks_ms()
        codes = img.find_qrcodes()  # Attempt QR decoding
        self.last_decoding_time_ms = time.ticks_diff(time.ticks_ms(), decode_start)

        # Return first code if found
        if codes:
            self.successful_decodes += 1
            return codes[0]
        return None
        
################################################################################
    def getFps(self):
        """
        @brief Get current frames per second
        @return Current FPS as float
        """
        return self.clock.fps()

    def drawQrVisual(self, img, code):
        """
        @brief Draw visual indicator on detected QR code
        @param img Image object to draw on
        @param code QR code object containing rectangle coordinates
        """
        if code:
            # Draw red rectangle around QR code
            img.draw_rectangle(code.rect(), color=(255, 0, 0), thickness=3)

    def prepareScanData(self, code, cameraIp):
        """
        @brief Prepare complete scan data for Supabase including all QR metadata and timing
        @param code QR code object containing payload and metadata
        @param cameraIp IP address of the camera
        @return Dictionary containing all scan data for database upload
        """
        # Get rectangle coordinates
        rect = code.rect()

        # Map ECC level integer to string
        ecc_map = {0: "M", 1: "L", 2: "H", 3: "Q"}
        ecc_level = ecc_map.get(code.ecc_level(), "Unknown")

        # Determine decode method based on CNN usage
        decode_method = "CNN-OpenMV img.find_qrcodes()" if self.use_cnn else "OpenMV img.find_qrcodes()"

        return {
            "qr_payload": str(code.payload()),
            "decode_method": decode_method,
            "camera_ip": cameraIp,
            "camera_fps": round(self.getFps(), 1),
            "qr_region_x": rect[0],
            "qr_region_y": rect[1],
            "qr_region_width": rect[2],
            "qr_region_height": rect[3],
            "qr_version": code.version(),
            "qr_ecc_level": ecc_level,
            "cnn_enabled": self.use_cnn,
            "cnn_detection_time_ms": self.last_detection_time_ms,
            "qr_decoding_time_ms": self.last_decoding_time_ms
        }
