# QR Code CNN Model Training

This folder contains all the tools and scripts needed to train, test, and convert the binary CNN model for QR code detection on OpenMV.

## 📁 Folder Structure

```
DataSet/
├── RawDataCapture/          # Raw 320x240 BMP images from OpenMV camera
│   ├── QRraw/               # Images containing QR codes
│   └── NoQRraw/             # Images without QR codes
├── ProcessedDataset/        # Processed 96x96 JPG images (cropped center region)
│   ├── QR/                  # Processed QR images
│   └── NoQR/                # Processed non-QR images
├── TrainingDataset/         # Training and validation split
│   ├── train/
│   │   ├── QR/              # Training images with QR codes
│   │   └── NoQR/            # Training images without QR codes
│   └── val/
│       ├── QR/              # Validation images with QR codes
│       └── NoQR/            # Validation images without QR codes
├── Models/                  # Trained models
│   ├── qrBinaryCnn.h5       # Keras model (full precision)
│   └── qrClassifier.tflite  # TensorFlow Lite model (INT8 quantized)
└── [Python scripts]         # Training and conversion scripts
```

## 🔄 Complete Workflow

### 1. Data Collection
Capture raw training images using OpenMV camera:
- Save images to `RawDataCapture/QRraw/` (with QR codes)
- Save images to `RawDataCapture/NoQRraw/` (without QR codes)
- Images should be 320x240 BMP format (QVGA grayscale)

### 2. Data Preprocessing
**Script:** `cropAndConvertImages.py`

Processes raw images for training:
- Crops center 96x96 region (matching CNN input size)
- Converts from BMP to JPG (compression)
- Removes 'raw' from filenames
- Saves to `ProcessedDataset/`

```bash
python cropAndConvertImages.py
```

**What it does:**
- Input: `RawDataCapture/QRraw/*.bmp` → Output: `ProcessedDataset/QR/*.jpg`
- Input: `RawDataCapture/NoQRraw/*.bmp` → Output: `ProcessedDataset/NoQR/*.jpg`

### 3. Dataset Organization
Manually organize processed images into training/validation split:
- Move ~80% of images to `TrainingDataset/train/`
- Move ~20% of images to `TrainingDataset/val/`
- Maintain class balance (similar number of QR and NoQR images)

**Recommended split:**
```
TrainingDataset/
├── train/
│   ├── QR/      (e.g., 800 images)
│   └── NoQR/    (e.g., 800 images)
└── val/
    ├── QR/      (e.g., 200 images)
    └── NoQR/    (e.g., 200 images)
```

### 4. Model Training
**Script:** `trainBinaryCNN.py`

Trains the binary CNN classifier:
- Input size: 96x96 grayscale images
- Architecture: 3 Conv2D blocks + Dense layers
- Output: Binary classification (0=NoQR, 1=QR)
- Training features:
  - Early stopping (patience=10)
  - Learning rate reduction (patience=5)
  - Dropout (0.5) for regularization

```bash
python trainBinaryCNN.py
```

**Output:**
- `Models/qrBinaryCnn.h5` - Keras model (full precision)
- Training logs with accuracy/loss metrics

**Expected results:**
- Validation accuracy: >95%
- Training time: 10-30 minutes (depending on dataset size)

### 5. Model Testing (H5)
**Script:** `testH5file.py`

Validates the trained Keras model:
- Tests on sample QR images (should predict ~1.0)
- Tests on sample non-QR images (should predict ~0.0)

```bash
python testH5file.py
```

**Expected output:**
```
=== QR Images (should be ~1.0) ===
QR_001.jpg: 0.998523
QR_002.jpg: 0.995671
...

=== NO QR Images (should be ~0.0) ===
NoQR_001.jpg: 0.001234
NoQR_002.jpg: 0.003456
...
```

### 6. Model Conversion
**Script:** `convertToTFlite.py`

Converts Keras model to TensorFlow Lite with INT8 quantization:
- Input format: UINT8 (0-255)
- Output format: UINT8 (quantized)
- Uses representative dataset for calibration
- Optimized for embedded devices (OpenMV Portenta)

```bash
python convertToTFlite.py
```

**Output:**
- `Models/qrClassifier.tflite` - Quantized TFLite model
- Model size: ~600-700 KB (small enough for OpenMV)
- Includes verification tests

### 7. Model Testing (TFLite)
**Script:** `testTFliteFile.py`

Validates the quantized TFLite model:
- Tests quantization accuracy
- Ensures model still performs well after INT8 conversion

```bash
python testTFliteFile.py
```

**Expected output:**
```
Input: <class 'numpy.uint8'> [1, 96, 96, 1]
Output: <class 'numpy.uint8'> [1, 1]
Output quantization: scale=0.00390625, zero_point=0

=== QR Images (should be ~1.0) ===
QR_001.jpg: 0.996094
QR_002.jpg: 0.992188
...

=== NO QR Images (should be ~0.0) ===
NoQR_001.jpg: 0.003906
NoQR_002.jpg: 0.007812
...
```

### 8. Deployment
**Final step:** Copy `qrClassifier.tflite` to OpenMV camera:
1. Connect OpenMV to computer
2. Copy `Models/qrClassifier.tflite` to OpenMV's root directory
3. Ensure filename matches `model_path` in `binaryCnnScanner.py`

## 📦 Dependencies

Install required packages:

```bash
pip install -r requirements.txt
```

**requirements.txt contents:**
```
tensorflow>=2.10.0
pillow>=9.0.0
numpy>=1.21.0
```

## 🎯 Model Architecture

```
Input (96x96x1 grayscale)
    ↓
Conv2D (16 filters, 3x3) + ReLU + MaxPool → 48x48x16
    ↓
Conv2D (32 filters, 3x3) + ReLU + MaxPool → 24x24x32
    ↓
Conv2D (64 filters, 3x3) + ReLU + MaxPool → 12x12x64
    ↓
Flatten → 9216 features
    ↓
Dense (64 units) + ReLU + Dropout (0.5)
    ↓
Dense (1 unit) + Sigmoid → Output (0-1)
```

**Total parameters:** ~600K (before quantization)
**TFLite size:** ~600KB (after INT8 quantization)

## 🔍 Model Performance

**Metrics to monitor:**
- **Validation Accuracy:** Should be >95%
- **False Positives:** Non-QR images classified as QR (minimize this)
- **False Negatives:** QR images classified as non-QR (acceptable if low)
- **Inference Time:** ~100-150ms on OpenMV Portenta

## 🚨 Troubleshooting

### Low Accuracy (<90%)
- **Solution:** Collect more training data (aim for 1000+ images per class)
- **Solution:** Ensure balanced dataset (equal QR and NoQR samples)
- **Solution:** Verify image quality (clear, properly lit QR codes)

### Model Too Large (>1MB)
- **Solution:** Reduce model complexity (fewer filters/layers)
- **Solution:** Ensure INT8 quantization is working
- **Solution:** Check `convertToTFlite.py` settings

### Quantization Errors
- **Solution:** Verify representative dataset contains diverse samples
- **Solution:** Check input normalization (0-255 for UINT8)
- **Solution:** Ensure output dequantization formula is correct

### Different Results Between H5 and TFLite
- **Expected:** Small differences due to quantization (~1-2% accuracy drop)
- **Problem:** Large differences (>5%) indicate quantization issues
- **Solution:** Check representative dataset quality and size

## 📊 Data Collection Tips

**For QR images:**
- Vary QR code versions (1-10)
- Vary QR code positions (center, off-center, corners)
- Vary lighting conditions
- Include different backgrounds
- Include partially visible QR codes (edges cut off)

**For Non-QR images:**
- Random patterns and textures
- Text documents
- Blank/uniform surfaces
- Natural scenes
- Other barcodes (1D barcodes, Data Matrix, etc.)

**Balance is key:**
- Equal number of QR and NoQR images
- Similar diversity in both classes

## 🔄 Retraining the Model

To improve the model with new data:

1. Add new images to `RawDataCapture/`
2. Run `cropAndConvertImages.py`
3. Move processed images to `TrainingDataset/train/` and `val/`
4. Run `trainBinaryCNN.py` (will overwrite existing model)
5. Test with `testH5file.py`
6. Convert with `convertToTFlite.py`
7. Test with `testTFliteFile.py`
8. Deploy to OpenMV

## 📝 Notes

- **Image Format:** OpenMV captures QVGA (320x240), but CNN uses center 96x96 crop
- **Grayscale Only:** Color not needed for QR detection, saves memory
- **INT8 Quantization:** Critical for fitting on OpenMV's limited RAM
- **Model File:** `qrClassifier.tflite` must be in OpenMV root directory
- **Class Order:** Important! 0=NoQR, 1=QR (defined in training script)

## 🎓 Understanding the CNN

The CNN acts as a **pre-filter** before QR decoding:
- **Fast:** 100-150ms inference time
- **Purpose:** Quickly reject frames without QR codes
- **Benefit:** Avoids unnecessary  QR decoding on empty frames
- **Result:** Intelligent QR scanner that only decodes when needed

**Workflow:**
```
Camera Frame → CNN (has QR?) → If Yes: QR Decode → If No: Skip
```

This is much smarter than trying to decode QR codes in every frame!
