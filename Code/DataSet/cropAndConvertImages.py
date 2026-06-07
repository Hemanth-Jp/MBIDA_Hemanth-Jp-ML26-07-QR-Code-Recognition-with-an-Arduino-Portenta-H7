"""
@file cropAndConvertImages.py
@brief Crop and convert training images
@details Processes raw camera captures (320x240 BMP) by cropping to center 96x96
         and converting to JPG format for CNN training
"""

from PIL import Image
import os
import glob

def cropAndConvert(inputFolder, outputFolder):
    """
    @brief Crop center 96x96 from 320x240 images and convert to JPG
    @details Extracts the center region of interest matching CNN input size
             and saves in compressed JPG format
    @param inputFolder Path to folder containing raw BMP images
    @param outputFolder Path to folder where processed JPGs will be saved
    """
    
    # Create output directory if it doesn't exist
    os.makedirs(outputFolder, exist_ok=True)
    
    # Calculate crop coordinates (center 96x96 from 320x240)
    xOffset = (320 - 96) // 2  # 112 pixels from left
    yOffset = (240 - 96) // 2  # 72 pixels from top
    cropBox = (xOffset, yOffset, xOffset + 96, yOffset + 96)
    
    # Find all BMP images in input folder
    imageFiles = glob.glob(os.path.join(inputFolder, "*.bmp"))
    
    # Print processing header
    print(f"\n{'='*60}")
    print(f"Starting image processing")
    print(f"Source: {inputFolder}")
    print(f"Destination: {outputFolder}")
    print(f"Total images found: {len(imageFiles)}")
    print(f"Crop dimensions: 96x96 (center crop from 320x240)")
    print(f"{'='*60}\n")
    
    # Process each image
    for i, imgPath in enumerate(imageFiles):
        # Load image and convert to grayscale
        img = Image.open(imgPath).convert('L')
        
        # Crop to center 96x96 region
        imgCropped = img.crop(cropBox)
        
        # Generate output filename
        # Keep original filename but remove 'raw' and change extension to .jpg
        originalName = os.path.basename(imgPath)
        baseName = os.path.splitext(originalName)[0]
        cleanName = baseName.replace('raw', '').replace('Raw', '')
        outputName = cleanName + ".jpg"
        outputPath = os.path.join(outputFolder, outputName)
        
        # Save as JPG with high quality
        imgCropped.save(outputPath, quality=95)
    
    # Print completion summary
    print(f"\n{'='*60}")
    print(f"✓ Processing complete!")
    print(f"✓ Successfully saved {len(imageFiles)} images to {outputFolder}")
    print(f"{'='*60}\n")

# Usage
if __name__ == "__main__":
    # Crop images WITH QR codes
    cropAndConvert(
        inputFolder="RawDataCapture/QRraw",
        outputFolder="ProcessedDataset/QR"
    )
    
    # Crop images WITHOUT QR codes
    cropAndConvert(
        inputFolder="RawDataCapture/NoQRraw",
        outputFolder="ProcessedDataset/NoQR"
    )
