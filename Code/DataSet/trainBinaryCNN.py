"""
@file trainBinaryCNN.py
@brief Train binary CNN for QR code detection
@details Trains a convolutional neural network to classify images as containing
         QR codes or not. Uses data augmentation, early stopping, and learning
         rate scheduling for optimal performance.
"""

import tensorflow as tf
from tensorflow import keras
import os

# Training hyperparameters
imgSize = 96  # Input image dimensions (96x96)
batchSize = 32  # Number of samples per training batch
epochs = 50  # Maximum training epochs (early stopping may end sooner)

# Print training configuration
print(f"\n{'='*60}")
print(f"QR Code Detection Model Training")
print(f"{'='*60}")
print(f"Image size: {imgSize}x{imgSize}")
print(f"Batch size: {batchSize}")
print(f"Epochs: {epochs}")
print(f"{'='*60}\n")

# Load training data with EXPLICIT class order
# IMPORTANT: Class order determines output mapping (0=NoQR, 1=QR)
trainDs = keras.utils.image_dataset_from_directory(
    'TrainingDataset/train',
    image_size=(imgSize, imgSize),
    batch_size=batchSize,
    color_mode='grayscale',  # Single channel (grayscale)
    shuffle=True,  # Shuffle data for better training
    seed=42,  # Fixed seed for reproducibility
    class_names=['NoQR', 'QR']  # IMPORTANT: Explicit order!
)

# Load validation data with same class order
valDs = keras.utils.image_dataset_from_directory(
    'TrainingDataset/val',
    image_size=(imgSize, imgSize),
    batch_size=batchSize,
    color_mode='grayscale',
    seed=42,
    class_names=['NoQR', 'QR']  # IMPORTANT: Must match train!
)

# Verify class mapping
print(f"Class names: {trainDs.class_names}")
print(f"Class mapping: 0=NoQR, 1=QR\n")

# Normalize pixel values to 0-1 range
normalization = keras.layers.Rescaling(1./255)
trainDs = trainDs.map(lambda x, y: (normalization(x), y))
valDs = valDs.map(lambda x, y: (normalization(x), y))

# Build CNN model architecture
print(f"{'='*60}")
print(f"Building CNN model architecture...")
print(f"{'='*60}\n")

model = keras.Sequential([
    # Input layer
    keras.layers.Input(shape=(imgSize, imgSize, 1)),
    
    # First convolutional block
    keras.layers.Conv2D(16, 3, padding='same', activation='relu'),  # 16 filters, 3x3 kernel
    keras.layers.MaxPooling2D(),  # 2x2 pooling (reduces to 48x48)
    
    # Second convolutional block
    keras.layers.Conv2D(32, 3, padding='same', activation='relu'),  # 32 filters
    keras.layers.MaxPooling2D(),  # Reduces to 24x24
    
    # Third convolutional block
    keras.layers.Conv2D(64, 3, padding='same', activation='relu'),  # 64 filters
    keras.layers.MaxPooling2D(),  # Reduces to 12x12
    
    # Fully connected layers
    keras.layers.Flatten(),  # Flatten feature maps
    keras.layers.Dense(64, activation='relu'),  # Hidden layer with 64 units
    keras.layers.Dropout(0.5),  # 50% dropout for regularization
    keras.layers.Dense(1, activation='sigmoid')  # Output: 0=NoQR, 1=QR
])

# Compile model
model.compile(
    optimizer='adam',  # Adam optimizer
    loss='binary_crossentropy',  # Binary classification loss
    metrics=['accuracy']  # Track accuracy during training
)

# Print model architecture summary
print(model.summary())

# Start training
print(f"\n{'='*60}")
print(f"Starting training...")
print(f"{'='*60}\n")

# Train model with callbacks
history = model.fit(
    trainDs,
    validation_data=valDs,
    epochs=epochs,
    callbacks=[
        # Stop training if validation loss doesn't improve for 10 epochs
        keras.callbacks.EarlyStopping(patience=10, restore_best_weights=True),
        # Reduce learning rate if validation loss plateaus for 5 epochs
        keras.callbacks.ReduceLROnPlateau(patience=5, factor=0.5)
    ]
)

# Save trained model
os.makedirs('Models', exist_ok=True)
modelPath = 'Models/qrBinaryCnn.h5'
model.save(modelPath)

# Print training summary
print(f"\n{'='*60}")
print(f"✓ Training complete!")
print(f"✓ Model saved: {modelPath}")
print(f"✓ Final validation accuracy: {history.history['val_accuracy'][-1]:.3f}")
print(f"{'='*60}\n")
