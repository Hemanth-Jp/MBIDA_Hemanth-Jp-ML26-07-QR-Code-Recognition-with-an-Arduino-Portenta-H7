# QR Code Scanner with CNN Pre-filtering

OpenMV-based QR code scanner with optional CNN pre-filtering, WiFi connectivity, and Supabase database integration. Designed for OpenMV Portenta H7 with firmware v4.7.0+.

## 🎯 Features

- **CNN Pre-filtering:** Optional neural network to quickly reject frames without QR codes
- **QR Code Detection:** Standard OpenMV QR decoding (versions 1-40, all ECC levels)
- **WiFi Connectivity:** Automatic WiFi connection with visual feedback
- **Supabase Integration:** Automatic upload of scan results to cloud database
- **LED Status Indicators:** Visual feedback for all system states
- **Lockout Period:** 6-second cooldown after successful scan (prevents duplicates)

## 📁 File Structure

```
QRcodeRecognitionCode/
├── main.py                  # Main application entry point
├── binaryCnnScanner.py      # CNN and QR detection logic
├── networkManager.py        # WiFi and Supabase upload handling
├── ledController.py         # LED visual feedback controller
├── config.py                # All configuration settings
├── urequests.py             # HTTP client library for MicroPython
└── qrClassifier.tflite      # CNN model (must be deployed separately)
```

## 🚀 Quick Start

### 1. Hardware Requirements
- **OpenMV Portenta H7** (or compatible OpenMV board)
- **RGB LED** connected to pins 1, 2, 3 (or modify `config.py`)
- **WiFi network** access
- **Supabase account** (for cloud database)

### 2. Install Files
1. Connect OpenMV to computer via USB
2. Copy all `.py` files to OpenMV's root directory
3. Copy `qrClassifier.tflite` to OpenMV's root directory (if using CNN)
4. Ensure `main.py` is in the root (runs automatically on boot)

### 3. Configure Settings
Edit `config.py` to match your environment:

```python
# WiFi Settings
wifiSsid = "YOUR_WIFI_NAME"
wifiPassword = "YOUR_WIFI_PASSWORD"

# Supabase Settings
supabaseUrl = "your-project.supabase.co"
supabaseKey = "your-supabase-key"

# CNN Settings
cnnEnabled = True  # Set to False to disable CNN
cnnThreshold = 0.9  # Confidence threshold (0.0-1.0)
```

### 4. Run
- Power on OpenMV or press Reset button
- System will automatically:
  1. Initialize camera
  2. Load CNN model (if enabled)
  3. Connect to WiFi
  4. Start scanning for QR codes

## 🎨 LED Status Indicators

The RGB LED provides visual feedback for all system states:

| LED Color | Status | Meaning |
|-----------|--------|---------|
| 🔵 **Blue Blinking** | Connecting | WiFi connection in progress |
| 🟢 **Green Solid** | Ready | System ready to scan QR codes |
| ⚪ **White Solid** | Uploading | Uploading scan data to Supabase |
| 🩵 **Cyan Solid** | Locked | 6-second lockout after successful scan |
| 🔴 **Red Blinking** | Error | Upload failed or QR decode error |
| 🟣 **Purple Solid** | Fatal Error | WiFi connection failed - system halted |
| 🟡 **Yellow Solid** | Fatal Error | CNN load failed (when required) - system halted |

**Fatal Errors (System Halts):**
- **Purple (Red + Blue):** WiFi connection failed
- **Yellow (Red + Green):** CNN model failed to load when `cnnEnabled = True`

Both fatal errors require fixing the issue and resetting the device.

## ⚙️ Configuration Options

### WiFi Configuration
```python
wifiSsid = "YourNetworkName"        # WiFi SSID
wifiPassword = "YourPassword"        # WiFi password
wifiTimeout = 30                     # Connection timeout (seconds)
```

### CNN Configuration
```python
cnnEnabled = True                    # Enable/disable CNN pre-filtering
cnnThreshold = 0.9                   # Detection threshold (0.0-1.0)
```

**Threshold tuning:**
- **Higher (0.95-0.99):** More strict, fewer false positives, might miss some QR codes
- **Lower (0.70-0.85):** More permissive, catches more QR codes, more false positives
- **Recommended:** 0.90

**Disabling CNN:**
- Set `cnnEnabled = False` to use standard OpenMV detection only
- System will still work, just without pre-filtering optimization

### Supabase Configuration
```python
supabaseUrl = "yourproject.supabase.co"       # Your Supabase project URL
supabaseKey = "your-api-key"                  # Anon or service key
tableName = "qrcodes"                         # Database table name
```

**Database Schema:** The table should have these columns:
```sql
qr_payload TEXT              -- QR code content
decode_method TEXT           -- "CNN-OpenMV" or "OpenMV"
camera_ip TEXT               -- Camera's IP address
camera_fps REAL              -- Current FPS
qr_region_x INTEGER          -- QR code X position
qr_region_y INTEGER          -- QR code Y position
qr_region_width INTEGER      -- QR code width
qr_region_height INTEGER     -- QR code height
qr_version INTEGER           -- QR version (1-40)
qr_ecc_level TEXT            -- Error correction level (L/M/Q/H)
cnn_enabled BOOLEAN          -- Was CNN used?
cnn_detection_time_ms INTEGER -- CNN inference time
qr_decoding_time_ms INTEGER  -- QR decode time
created_at TIMESTAMP         -- Auto-generated timestamp
```

### Camera Configuration
```python
cameraPixformat = "GRAYSCALE"        # "GRAYSCALE" or "RGB565"
cameraFramesize = "QVGA"             # "QVGA" (320x240)
cameraSkipFrames = 2000              # Initial stabilization time (ms)
cameraAutoGain = False               # Auto-gain control
cameraLensCorrection = 1.8           # Lens distortion correction
```

### System Configuration
```python
lockoutPeriodMs = 6000               # Cooldown after scan (ms)
statusUpdateInterval = 30            # Status print frequency (frames)
uploadIndicatorDelay = 2000          # Upload LED duration (ms)
```

### LED Pin Configuration
```python
ledRedPin = 1                        # Red LED GPIO pin
ledGreenPin = 2                      # Green LED GPIO pin
ledBluePin = 3                       # Blue LED GPIO pin
```

## 🔧 How It Works

### Main Loop Flow
```
1. Initialize Components
   ├── Camera setup
   ├── CNN model loading (if enabled)
   └── LED controller

2. WiFi Connection
   ├── Blue LED blinking during connection
   ├── Success: Green LED
   └── Failure: Purple LED + HALT

3. Main Scanning Loop
   ├── Capture frame
   ├── Check lockout period
   │   └── If locked: Show cyan LED, skip detection
   ├── CNN Pre-filter (if enabled)
   │   ├── Extract 96x96 center region
   │   ├── Run CNN inference
   │   └── If confidence < threshold: Skip QR decode
   ├── QR Code Decoding
   │   └── OpenMV find_qrcodes()
   ├── If QR found:
   │   ├── Show white LED (uploading)
   │   ├── Prepare scan data
   │   ├── Upload to Supabase
   │   ├── Start lockout period
   │   └── Show upload result
   └── Repeat
```

### CNN Pre-filtering Benefits
- **Fast:** 10-30ms inference time
- **Purpose:** Quickly reject frames without QR codes
- **Benefit:** Avoids unnecessary QR decoding on empty frames
- **Result:** Intelligent QR scanner that only decodes when needed

**Performance Comparison:**
| Mode | Empty Frame Time | QR Frame Time | Typical FPS |
|------|------------------|---------------|-------------|
| CNN Enabled | ~130ms (decode skip) | ~(130+35)ms (CNN + full decode) | 5-10 FPS |
| CNN Disabled | ~35ms (full decode) | ~35ms (full decode) | 30-60 FPS |

## 📊 Uploaded Data Format

Each successful QR scan uploads this JSON to Supabase:

```json
{
  "qr_payload": "https://example.com",
  "decode_method": "CNN-OpenMV",
  "camera_ip": "192.168.1.100",
  "camera_fps": 35.2,
  "qr_region_x": 112,
  "qr_region_y": 72,
  "qr_region_width": 96,
  "qr_region_height": 96,
  "qr_version": 3,
  "qr_ecc_level": "M",
  "cnn_enabled": true,
  "cnn_detection_time_ms": 12,
  "qr_decoding_time_ms": 28
}
```

**Decode Methods:**
- `"CNN-OpenMV img.find_qrcodes()"`: CNN pre-filtering was used
- `"OpenMV img.find_qrcodes()"`: Standard OpenMV detection only

## 🚨 Troubleshooting

### System halts with Purple LED
**Problem:** WiFi connection failed

**Solutions:**
1. Verify WiFi credentials in `config.py`
2. Check WiFi signal strength
3. Ensure WiFi network is 2.4GHz (many OpenMV boards don't support 5GHz)
4. Check WiFi network is not using enterprise authentication

### System halts with Yellow LED
**Problem:** CNN model failed to load (when `cnnEnabled = True`)

**Solutions:**
1. Verify `qrClassifier.tflite` exists in OpenMV root directory
2. Check file is not corrupted (should be ~600KB)
3. Ensure OpenMV firmware supports `ml` module (v4.7.0+)
4. Set `cnnEnabled = False` in `config.py` to disable CNN

### QR codes not detected
**Problem:** Scanner doesn't find QR codes

**Solutions:**
1. Check lighting (too bright or too dark affects detection)
2. Ensure QR code is in focus
3. Try larger QR codes (versions 1-5 work best)
4. Lower `cnnThreshold` in `config.py` (try 0.80)
5. Set `cnnEnabled = False` to test without CNN
6. Check QR code is not damaged or distorted

### False positives (detects QR when none present)
**Problem:** CNN thinks frames have QR codes when they don't

**Solutions:**
1. Increase `cnnThreshold` in `config.py` (try 0.95)
2. Retrain CNN model with more diverse non-QR images
3. Set `cnnEnabled = False` to disable CNN filtering

### Upload failures (Red blinking LED)
**Problem:** Supabase upload fails

**Solutions:**
1. Verify Supabase credentials in `config.py`
2. Check WiFi connection is stable
3. Verify Supabase table exists and has correct schema
4. Check Supabase API key has write permissions
5. Monitor OpenMV serial console for error messages


### Duplicate scans
**Problem:** Same QR code scanned multiple times rapidly

**Solutions:**
1. Increase `lockoutPeriodMs` in `config.py` (default: 6000ms)
2. Move QR code out of view during lockout (cyan LED)

## 🔄 Updating the System

### Update Configuration
1. Edit `config.py` on OpenMV
2. Reset OpenMV or power cycle

### Update Code
1. Copy new `.py` files to OpenMV (overwrite existing)
2. Reset OpenMV

### Update CNN Model
1. Train new model (see DataSet README)
2. Copy new `qrClassifier.tflite` to OpenMV (overwrite existing)
3. Reset OpenMV

## 📈 Performance Monitoring

The system prints status updates to serial console:

```
Camera initialized
✓ CNN model loaded via ml.Model
Connecting to WiFi...
WiFi OK! IP: 192.168.1.100

FPS: 35.2  | WiFi: True
CNN confidence: 0.956 (threshold: 0.9)
  CNN time: 12ms
  → CNN accepted!
QR Found: https://example.com
  → Sending to Supabase...
  → Status: 201
Upload Success!

FPS: 34.8  | WiFi: True
```

**Metrics to watch:**
- **FPS:** Should be >5 for smooth operation
- **CNN time:** Should be <150ms
- **QR decode time:** Should be <50ms
- **WiFi status:** Should always be True

## 🧪 Testing

### Test WiFi Connection
1. Set correct credentials in `config.py`
2. Boot OpenMV
3. Watch for blue blinking → green solid
4. Check serial console for IP address

### Test CNN Model
1. Point camera at various scenes
2. Watch serial console for CNN confidence values
3. Values should be high (~0.95+) for QR codes
4. Values should be low (~0.1-) for non-QR scenes

### Test QR Detection
1. Display QR code on phone/monitor
2. Point camera at QR code
3. Should see:
   - White LED (uploading)
   - "QR Found" in console
   - "Upload Success" in console
   - Cyan LED (lockout)

### Test Lockout
1. Scan a QR code successfully
2. Watch for cyan LED (6 seconds)
3. During cyan LED, QR codes should be ignored
4. After cyan → green, scanning resumes

## 📚 Advanced Topics

### Custom Database Schema
Modify `prepareScanData()` in `binaryCnnScanner.py` to change uploaded data:

```python
def prepareScanData(self, code, cameraIp):
    return {
        "qr_payload": str(code.payload()),
        "custom_field": "your_value",
        # ... other fields
    }
```

### Multiple Cameras
Each camera needs:
- Unique WiFi connection (or same network)
- Same Supabase configuration
- Different `camera_ip` will identify each camera

### Offline Mode
To run without Supabase:
1. Comment out upload code in `main.py`
2. Store data locally or process differently
3. LED will still indicate detection

## 📝 Notes

- **Firmware:** Requires OpenMV firmware v4.7.0 or newer (for `ml` module)
- **Memory:** CNN model uses ~1.5MB RAM during inference
- **Power:** Consider external power for continuous operation
- **Storage:** All files + model must fit in OpenMV flash (~2MB available)
- **Network:** Only 2.4GHz WiFi supported on most OpenMV boards

## 🆘 Getting Help

1. **Check serial console:** Most errors are logged with details
2. **LED colors:** Indicate current system state
3. **Test components individually:** WiFi → CNN → QR detection
4. **Simplify:** Disable CNN to isolate issues
5. **Verify hardware:** Check LED connections, WiFi antenna, camera focus

## 🎓 Learning Resources

- **OpenMV Documentation:** https://docs.openmv.io/
- **TensorFlow Lite:** https://www.tensorflow.org/lite
- **Supabase Docs:** https://supabase.com/docs
- **QR Code Specs:** ISO/IEC 18004

