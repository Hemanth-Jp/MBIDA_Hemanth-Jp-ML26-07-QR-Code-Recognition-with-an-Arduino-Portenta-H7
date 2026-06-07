"""
@file testTFliteFile.py
@brief Test TensorFlow Lite model accuracy
@details Validates that the quantized TFLite model correctly classifies
         QR and non-QR images with INT8 quantization
"""

import tensorflow as tf
import numpy as np
from PIL import Image
import glob

# Load TFLite model
interpreter = tf.lite.Interpreter(model_path='Models/qrClassifier.tflite')
interpreter.allocate_tensors()

# Get input and output tensor details
inputDetails = interpreter.get_input_details()
outputDetails = interpreter.get_output_details()

# Get quantization parameters
inputScale, inputZeroPoint = inputDetails[0]['quantization']
outputScale, outputZeroPoint = outputDetails[0]['quantization']

# Print model information
print("Testing TFLite model...\n")
print(f"Input: {inputDetails[0]['dtype']} {inputDetails[0]['shape']}")
print(f"Output: {outputDetails[0]['dtype']} {outputDetails[0]['shape']}")
print(f"Output quantization: scale={outputScale}, zero_point={outputZeroPoint}\n")

# === Test with QR images (should predict ~1.0) ===
print("=== QR Images (should be ~1.0) ===")
qrImages = glob.glob('TrainingDataset/train/QR/*.jpg')[:5]

for imgPath in qrImages:
    # Load and preprocess image
    img = Image.open(imgPath).convert('L')  # Convert to grayscale
    img = img.resize((96, 96))  # Resize to model input
    imgArray = np.array(img, dtype=np.uint8)  # Keep as uint8 (0-255)
    imgArray = np.expand_dims(imgArray, axis=(0, -1))  # Add batch and channel dims
    
    # Set input tensor
    interpreter.set_tensor(inputDetails[0]['index'], imgArray)
    
    # Run inference
    interpreter.invoke()
    
    # Get output tensor (quantized)
    output = interpreter.get_tensor(outputDetails[0]['index'])
    
    # Dequantize output to float
    outputFloat = (output.astype(np.float32) - outputZeroPoint) * outputScale
    
    print(f"{imgPath.split('/')[-1]}: {outputFloat[0][0]:.6f}")

# === Test with NO QR images (should predict ~0.0) ===
print("\n=== NO QR Images (should be ~0.0) ===")
noQrImages = glob.glob('TrainingDataset/train/NoQR/*.jpg')[:5]

for imgPath in noQrImages:
    # Load and preprocess image
    img = Image.open(imgPath).convert('L')  # Convert to grayscale
    img = img.resize((96, 96))  # Resize to model input
    imgArray = np.array(img, dtype=np.uint8)  # Keep as uint8 (0-255)
    imgArray = np.expand_dims(imgArray, axis=(0, -1))  # Add batch and channel dims
    
    # Set input tensor
    interpreter.set_tensor(inputDetails[0]['index'], imgArray)
    
    # Run inference
    interpreter.invoke()
    
    # Get output tensor (quantized)
    output = interpreter.get_tensor(outputDetails[0]['index'])
    
    # Dequantize output to float
    outputFloat = (output.astype(np.float32) - outputZeroPoint) * outputScale
    
    print(f"{imgPath.split('/')[-1]}: {outputFloat[0][0]:.6f}")

print("\n✓ If QR≈1.0 and NO_QR≈0.0, TFLite model is working correctly!")
