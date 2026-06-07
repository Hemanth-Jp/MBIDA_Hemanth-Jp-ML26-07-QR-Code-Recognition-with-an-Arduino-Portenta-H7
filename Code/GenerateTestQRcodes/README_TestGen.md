# QR Code Test Generator & Benchmark Suite

This folder contains tools for generating standardized QR code test sets and benchmarking different QR code detection libraries. Used for testing and validating QR scanner performance across different versions, error correction levels, and detection methods.

## 📁 Folder Structure

```
GenerateTestQRcodes/
├── GenerateTestQRcodes.py       # Interactive QR code test set generator
├── QRbenchmark.py          # Multi-library benchmark and Supabase uploader
└── qr-test-codes/          # Generated QR code test images
    ├── ECC-L/              # Low error correction (7% recovery)
    ├── ECC-M/              # Medium error correction (15% recovery)
    ├── ECC-Q/              # Quartile error correction (25% recovery)
    └── ECC-H/              # High error correction (30% recovery)
```

## 🎯 Purpose

### GenerateTestQRcodes.py
Generates comprehensive test sets of QR codes with:
- Configurable version ranges (1-40)
- All error correction levels (L, M, Q, H)
- Labeled images for easy identification
- Organized directory structure

### QRbenchmark.py
Benchmarks multiple QR detection libraries:
- **pyzbar** - Popular Python QR decoder
- **qreader** - ML-based QR reader
- **OpenCV** - cv2.QRCodeDetector

Uploads results to Supabase for performance analysis and comparison with OpenMV hardware.

## 🚀 Quick Start

### 1. Install Dependencies

```bash
pip install qrcode pillow opencv-python pyzbar qreader requests
```

**requirements.txt:**
```
qrcode>=7.3.1
pillow>=9.0.0
opencv-python>=4.5.0
pyzbar>=0.1.9
qreader>=3.0.0
requests>=2.28.0
```

### 2. Generate QR Code Test Set

```bash
python GenerateTestQRcodes.py
```

**Interactive prompts:**
1. Minimum version (1-40): `1`
2. Maximum version (1-40): `8`
3. ECC levels (L/M/Q/H): `M` or `LMQH`
4. Confirm generation: `y`

**Example output:**
```
================================================
QR Code Test Generator
================================================

Minimum version (1-40): 1
Maximum version (1-40): 8

Error Correction Levels:
  L = Low (7% recovery)
  M = Medium (15% recovery) - recommended
  Q = Quartile (25% recovery)
  H = High (30% recovery)

Enter ECC levels (e.g., 'M' or 'LMQ' or 'LMQH'): M

📊 Generating 8 QR codes:
   Versions: 1-8 (8 versions)
   ECC Levels: M (1 levels)

Proceed? (y/n): y

================================================
ECC M: 15% recovery
  V 5: 37×37 modules
  V 8: 49×49 modules

================================================
✓ Generated 8 QR codes
✓ Saved to 'qr-test-codes/'

📁 Directory structure:
   qr-test-codes/ECC-M/ (8 codes)
```

### 3. Run Benchmark

```bash
python QRbenchmark.py
```

**Interactive prompts:**
1. QR codes folder path: `qr-test-codes` (or press Enter for default)

**Example output:**
```
============================================================
QR Code Benchmark
============================================================
Images found: 32
Libraries: pyzbar qreader opencv
============================================================

📄 qr-v01-eccM.png
  ✓ pyzbar: 45ms
  ✓ qreader: 152ms
  ✓ opencv: 12ms
    → Uploaded to Supabase
    → Uploaded to Supabase
    → Uploaded to Supabase

📄 qr-v02-eccM.png
  ✓ pyzbar: 48ms
  ✓ qreader: 158ms
  ✗ opencv: failed (35ms)
    → Uploaded to Supabase
    → Uploaded to Supabase

============================================================
✓ Completed benchmark of 32 images
============================================================
```

## 📖 Detailed Usage

### GenerateTestQRcodes.py

**What it does:**
1. Generates QR codes with specific versions and ECC levels
2. Creates payloads sized to force exact QR version
3. Adds descriptive labels to each image
4. Organizes into ECC-level subdirectories
5. Auto-adjusts box size for readability

**Payload Format:**
```
V[VERSION][ECC]:[PADDING]

Examples:
V01M:AAAA...      # Version 1, ECC M
V05Q:AAAA...      # Version 5, ECC Q
V10H:AAAA...      # Version 10, ECC H
```

**QR Code Versions:**
| Version | Module Size | Typical Use |
|---------|-------------|-------------|
| 1 | 21×21 | URLs, small data |
| 2-5 | 25×37 | URLs, contact info |
| 6-10 | 41×57 | Longer URLs, paragraphs |
| 11-20 | 61×97 | Documents, large data |
| 21-40 | 101×177 | Very large data (rare) |

**Error Correction Levels:**
| Level | Recovery | Use Case |
|-------|----------|----------|
| L | 7% | Clean environments, large codes |
| M | 15% | General use (recommended) |
| Q | 25% | Partially obscured codes |
| H | 30% | Damaged/dirty environments |

**Generated Image Structure:**
```
qr-test-codes/
├── ECC-L/
│   ├── qr-v01-eccL.png
│   ├── qr-v02-eccL.png
│   └── ...
├── ECC-M/
│   ├── qr-v01-eccM.png
│   ├── qr-v02-eccM.png
│   └── ...
└── ...
```

Each image includes:
- QR code with 4-module quiet zone
- Label: "Version X | ECC Y | NxN"
- Subtext: Error recovery percentage

**Advanced Options:**

Generate specific range:
```python
# In script or modify interactively
minVersion = 1
maxVersion = 15
eccLevels = ['M', 'H']  # Only M and H
```

Custom output directory:
```python
# Modify in script
outputDir = "custom-qr-tests"
```

### QRbenchmark.py

**What it does:**
1. Recursively finds all PNG images in folder
2. Tests each image with available libraries
3. Measures decode time for each library
4. Extracts QR version and ECC from payload
5. Uploads results to Supabase for analysis

**Configuration:**

Update Supabase credentials in script:
```python
supabaseUrl = "yourproject.supabase.co"
supabaseKey = "your-anon-key"
tableName = "qrcodes"
```

**Uploaded Data Format:**
```json
{
  "qr_payload": "V01M:AAAA...",
  "decode_method": "pyzbar",
  "camera_ip": null,
  "camera_fps": null,
  "qr_region_x": null,
  "qr_region_y": null,
  "qr_region_width": null,
  "qr_region_height": null,
  "qr_version": 1,
  "qr_ecc_level": "M",
  "cnn_enabled": false,
  "cnn_detection_time_ms": 0,
  "qr_decoding_time_ms": 45
}
```

**Decode Methods:**
- `pyzbar` - Fast, reliable Python library
- `qreader` - ML-based, good with difficult codes
- `opencv` - Standard OpenCV detector

**Performance Comparison:**

Typical benchmark results:
| Library | Avg Speed | Success Rate | Notes |
|---------|-----------|--------------|-------|
| OpenCV | 10-20ms | 70-85% | Fast but limited version support |
| pyzbar | 40-60ms | 90-95% | Reliable, good all-around |
| qreader | 150-200ms | 85-90% | Slower but handles difficult codes |

**Metadata Extraction:**

The benchmark automatically parses QR payloads:
```python
Payload: "V05M:AAAA..."
Extracted:
  - qr_version: 5
  - qr_ecc_level: "M"
```

This enables analysis by version and ECC level in Supabase.

## 🔬 Use Cases

### 1. Testing OpenMV Performance
Generate test set → Benchmark on PC → Compare with OpenMV results in Supabase

**Workflow:**
```bash
# Generate test set
python GenerateTestQRcodes.py
# Versions: 1-10
# ECC: M

# Benchmark on PC
python QRbenchmark.py

# Display QR codes to OpenMV camera
# OpenMV uploads results to same Supabase table

# Query Supabase to compare:
# - OpenMV vs pyzbar vs qreader vs opencv
# - Which versions work best on OpenMV?
# - Which ECC levels are most reliable?
```

### 2. Version Support Testing
Test which QR versions your scanner supports

**Example:**
```bash
python GenerateTestQRcodes.py
# Versions: 1-20
# ECC: M

python QRbenchmark.py
# Check which versions failed
```

### 3. ECC Level Comparison
Compare error correction performance

**Example:**
```bash
python GenerateTestQRcodes.py
# Versions: 1-5
# ECC: LMQH (all levels)

python QRbenchmark.py
# Analyze: Does higher ECC = slower decode?
```

### 4. Library Performance Analysis
Compare decode speeds across libraries

**Supabase Query Example:**
```sql
SELECT 
  decode_method,
  AVG(qr_decoding_time_ms) as avg_time,
  COUNT(*) as total_scans
FROM qrcodes
WHERE decode_method IN ('pyzbar', 'qreader', 'opencv')
GROUP BY decode_method;
```

### 5. OpenMV CNN Validation
Test CNN model accuracy

**Workflow:**
1. Generate diverse test set (V1-V10, all ECC)
2. Display codes to OpenMV with CNN enabled
3. Check CNN detection rate in Supabase
4. Retrain if low accuracy

## 📊 Analyzing Results in Supabase

**Useful queries:**

**1. Success rate by QR version:**
```sql
SELECT 
  qr_version,
  decode_method,
  COUNT(*) as successes
FROM qrcodes
GROUP BY qr_version, decode_method
ORDER BY qr_version;
```

**2. Average decode time by method:**
```sql
SELECT 
  decode_method,
  AVG(qr_decoding_time_ms) as avg_ms,
  MIN(qr_decoding_time_ms) as min_ms,
  MAX(qr_decoding_time_ms) as max_ms
FROM qrcodes
GROUP BY decode_method;
```

**3. OpenMV vs PC comparison:**
```sql
SELECT 
  CASE 
    WHEN decode_method = 'CNN-OpenMV' THEN 'OpenMV'
    WHEN decode_method = 'OpenMV' THEN 'OpenMV'
    ELSE 'PC'
  END as platform,
  AVG(qr_decoding_time_ms) as avg_time
FROM qrcodes
GROUP BY platform;
```

**4. ECC level performance:**
```sql
SELECT 
  qr_ecc_level,
  decode_method,
  COUNT(*) as total,
  AVG(qr_decoding_time_ms) as avg_ms
FROM qrcodes
WHERE qr_ecc_level IS NOT NULL
GROUP BY qr_ecc_level, decode_method
ORDER BY qr_ecc_level;
```

## 🚨 Troubleshooting

### GenerateTestQRcodes.py Issues

**Problem: "No module named qrcode"**
```bash
pip install qrcode[pil]
```

**Problem: Generated QR codes are too small/large**

Modify box size in script:
```python
# For versions 1-5
boxSize = 15  # Larger boxes

# For versions 20+
boxSize = 4   # Smaller boxes
```

**Problem: QR codes don't encode to correct version**

The script calculates payload length to force specific versions. If incorrect:
1. Increase/decrease payload safety margin
2. Check capacity table accuracy
3. Verify QR library behavior

### QRbenchmark.py Issues

**Problem: "No module named pyzbar"**

Install dependencies:
```bash
# macOS
brew install zbar
pip install pyzbar

# Ubuntu/Debian
sudo apt-get install libzbar0
pip install pyzbar

# Windows
pip install pyzbar
```

**Problem: "No PNG images found"**

Check folder path:
```bash
python QRbenchmark.py
# Enter full path: /GenerateTestQRcodes/qr-test-codes
```

**Problem: Upload fails**

1. Check Supabase credentials
2. Verify table schema matches expected format
3. Check API key has write permissions
4. Test with simple request:
```python
import requests
response = requests.get(f"https://{supabaseUrl}/rest/v1/{tableName}?limit=1",
                       headers={"apikey": supabaseKey})
print(response.status_code)  # Should be 200
```

**Problem: Metadata extraction fails**

Ensure payload format is correct:
- Starts with "V"
- Version is 2 digits: V01, V10, V25
- ECC is single letter: L, M, Q, H
- Format: `V[VV][E]:...` or `V[VV]-ECC[E]:...`

**Problem: Some libraries fail on all codes**

Check library installation:
```bash
python -c "from pyzbar import pyzbar; print('pyzbar OK')"
python -c "from qreader import QReader; print('qreader OK')"
python -c "import cv2; print('opencv OK')"
```

## 🎓 Advanced Topics

### Custom Payload Format

Modify `generateTestPayload()` for custom data:
```python
def generateTestPayload(targetVersion, eccLevel):
    # ... capacity calculation ...
    
    # Custom payload
    payload = f"https://example.com/v{targetVersion}/{eccLevel}"
    
    return payload
```

### Batch Processing

Generate multiple test sets automatically:
```python
configs = [
    (1, 5, ['M']),        # Small codes, M only
    (6, 10, ['M', 'H']),  # Medium codes, M and H
    (11, 15, ['M']),      # Large codes, M only
]

for min_v, max_v, ecc_list in configs:
    # Generate each set...
```

### Custom Benchmark Metrics

Add custom metrics to benchmark:
```python
class QrBenchmark:
    def processImage(self, imgPath):
        # ... existing code ...
        
        # Add custom metrics
        scanData["custom_metric"] = calculate_something()
        scanData["image_size_kb"] = os.path.getsize(imgPath) / 1024
```

### Automated Testing Pipeline

```bash
#!/bin/bash
# generate_and_test.sh

# Generate test set
python GenerateTestQRcodes.py << EOF
1
10
M
y
EOF

# Run benchmark
python QRbenchmark.py << EOF
qr-test-codes
EOF

echo "Test complete! Check Supabase for results."
```

## 📝 Notes

- **Image Format:** PNG recommended (lossless)
- **Module Size:** Increases by 4 per version (V1=21, V2=25, V3=29...)
- **Quiet Zone:** 4 modules border (required by QR spec)
- **Capacity:** Varies by version, ECC, and data type
- **Labels:** Added for human readability, not scanned
- **Supabase:** Requires table with matching schema

## 🔄 Workflow Integration

**Complete testing workflow:**

```
1. Generate Test Set
   ↓
2. Benchmark on PC (baseline)
   ↓
3. Test on OpenMV (display codes to camera)
   ↓
4. Analyze Results in Supabase
   ↓
5. Identify Issues (low success versions/ECC)
   ↓
6. Retrain CNN or Adjust Thresholds
   ↓
7. Repeat
```

## 🆘 Getting Help

1. Check library documentation:
   - qrcode: https://github.com/lincolnloop/python-qrcode
   - pyzbar: https://github.com/NaturalHistoryMuseum/pyzbar
   - qreader: https://github.com/Eric-Canas/qrdet

2. Verify QR code specs: ISO/IEC 18004

3. Test individual components:
   - Generate single QR: Works?
   - Decode with library: Works?
   - Upload to Supabase: Works?

