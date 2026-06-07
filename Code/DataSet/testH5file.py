"""
@file testH5file.py
@brief Test H5 Keras model accuracy
@details Validates that the trained Keras model correctly classifies
         QR and non-QR images before TFLite conversion
"""

import tensorflow as tf
import numpy as np
from PIL import Image
import glob

# Load H5 model
model = tf.keras.models.load_model('Models/qrBinaryCnn.h5')

print("Testing H5 model...\n")

# === Test with QR images (should predict ~1.0) ===
print("=== QR Images (should be ~1.0) ===")
qrImages = glob.glob('TrainingDataset/train/QR/*.jpg')[:5]

for imgPath in qrImages:
    # Load and preprocess image
    img = Image.open(imgPath).convert('L')  # Convert to grayscale
    img = img.resize((96, 96))  # Resize to model input
    imgArray = np.array(img, dtype=np.float32) / 255.0  # Normalize to 0-1
    imgArray = np.expand_dims(imgArray, axis=(0, -1))  # Add batch and channel dims
    
    # Get prediction
    prediction = model.predict(imgArray, verbose=0)
    print(f"{imgPath.split('/')[-1]}: {prediction[0][0]:.6f}")

# === Test with NO QR images (should predict ~0.0) ===
print("\n=== NO QR Images (should be ~0.0) ===")
noQrImages = glob.glob('TrainingDataset/train/NoQR/*.jpg')[:5]

for imgPath in noQrImages:
    # Load and preprocess image
    img = Image.open(imgPath).convert('L')  # Convert to grayscale
    img = img.resize((96, 96))  # Resize to model input
    imgArray = np.array(img, dtype=np.float32) / 255.0  # Normalize to 0-1
    imgArray = np.expand_dims(imgArray, axis=(0, -1))  # Add batch and channel dims
    
    # Get prediction
    prediction = model.predict(imgArray, verbose=0)
    print(f"{imgPath.split('/')[-1]}: {prediction[0][0]:.6f}")

print("\n✓ If QR≈1.0 and NO_QR≈0.0, model is working correctly!")
