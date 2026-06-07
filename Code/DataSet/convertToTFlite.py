"""
@file convertToTFlite.py
@brief Convert Keras model to TensorFlow Lite format
@details Converts H5 model to TFLite with INT8 quantization for deployment
         on resource-constrained devices like OpenMV Portenta
"""

import tensorflow as tf
import numpy as np
import glob
import os
from PIL import Image

# Load original Keras model
model = tf.keras.models.load_model('Models/qrBinaryCnn.h5')
print("Original model parameters:", model.count_params())

def representativeDataset():
    """
    @brief Representative dataset for quantization
    @details Provides sample images for INT8 quantization calibration.
             Uses 100 QR and 100 non-QR images from training set.
    @yield Numpy array batches for calibration
    """
    # Collect sample images from both classes
    images = glob.glob('TrainingDataset/train/QR/*.jpg')[:100]
    images += glob.glob('TrainingDataset/train/NoQR/*.jpg')[:100]
    
    for imgPath in images:
        # Load and preprocess image
        img = Image.open(imgPath).convert('L')  # Convert to grayscale
        img = img.resize((96, 96))  # Resize to model input size
        imgArray = np.array(img, dtype=np.float32) / 255.0  # Normalize to 0-1
        imgArray = np.expand_dims(imgArray, axis=(0, -1))  # Add batch and channel dims
        yield [imgArray]

# Convert with INT8 quantization (smallest size for Portenta)
converter = tf.lite.TFLiteConverter.from_keras_model(model)
converter.optimizations = [tf.lite.Optimize.DEFAULT]  # Enable optimizations
converter.representative_dataset = representativeDataset  # Provide calibration data
converter.target_spec.supported_ops = [tf.lite.OpsSet.TFLITE_BUILTINS_INT8]  # Force INT8
converter.inference_input_type = tf.uint8  # Input as uint8 (0-255)
converter.inference_output_type = tf.uint8  # Output as uint8 (quantized)

# Perform conversion
tfliteModel = converter.convert()

# Save converted model
os.makedirs('Models', exist_ok=True)
tfliteFilename = 'Models/qrClassifier.tflite'
with open(tfliteFilename, 'wb') as f:
    f.write(tfliteModel)

print(f"\n✓ TFLite model saved: {len(tfliteModel)/1024:.1f} KB")

# Verify the converted model
print("\n=== Verifying TFLite Model ===")
interpreter = tf.lite.Interpreter(model_path=tfliteFilename)
interpreter.allocate_tensors()

# Get input/output tensor details
inputDetails = interpreter.get_input_details()
outputDetails = interpreter.get_output_details()

print(f"Input: {inputDetails[0]['dtype']} {inputDetails[0]['shape']}")
print(f"Output: {outputDetails[0]['dtype']} {outputDetails[0]['shape']}")

# Get quantization parameters for output
inputScale, inputZeroPoint = inputDetails[0]['quantization']
outputScale, outputZeroPoint = outputDetails[0]['quantization']
print(f"Output quantization: scale={outputScale}, zero_point={outputZeroPoint}")

# Test with QR image
qrImages = glob.glob('TrainingDataset/train/QR/QR*.jpg')
testImg = Image.open(qrImages[0]).convert('L')
testImg = testImg.resize((96, 96))
testArray = np.array(testImg, dtype=np.uint8)  # Keep as uint8
testArray = np.expand_dims(testArray, axis=(0, -1))

# Run inference
interpreter.set_tensor(inputDetails[0]['index'], testArray)
interpreter.invoke()
output = interpreter.get_tensor(outputDetails[0]['index'])

# Dequantize output to float
outputFloat = (output.astype(np.float32) - outputZeroPoint) * outputScale

print(f"\nTest QR image: {outputFloat[0][0]:.6f} (should be ~1.0)")

# Test with NO QR image
noqrImages = glob.glob('TrainingDataset/train/NoQR/NoQR*.jpg')
testImg2 = Image.open(noqrImages[0]).convert('L')
testImg2 = testImg2.resize((96, 96))
testArray2 = np.array(testImg2, dtype=np.uint8)  # Keep as uint8
testArray2 = np.expand_dims(testArray2, axis=(0, -1))

# Run inference
interpreter.set_tensor(inputDetails[0]['index'], testArray2)
interpreter.invoke()
output2 = interpreter.get_tensor(outputDetails[0]['index'])

# Dequantize output to float
outputFloat2 = (output2.astype(np.float32) - outputZeroPoint) * outputScale

print(f"Test NO QR image: {outputFloat2[0][0]:.6f} (should be ~0.0)")

print("\n✓ Conversion complete!")
print(f"✓ TFLite model location: {os.path.abspath(tfliteFilename)}")
