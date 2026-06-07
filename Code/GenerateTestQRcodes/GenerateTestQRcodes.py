"""
@file GenTestQRcodes.py
@brief QR Code Version Test Generator
@details Interactive script to generate custom QR test sets with configurable
         version ranges and error correction levels. Creates labeled QR codes
         for benchmarking and testing purposes.
"""

"""
QR Code Version Test Generator
Interactive script to generate custom QR test sets
"""

import qrcode
from PIL import Image, ImageDraw, ImageFont
import os

def generateTestPayload(targetVersion, eccLevel):
    """
    @brief Generate payload to force specific QR version and ECC level
    @details Creates a payload string of appropriate length to ensure the QR code
             generator uses the target version and ECC level
    @param targetVersion QR code version (1-40)
    @param eccLevel Error correction level ('L', 'M', 'Q', 'H')
    @return Generated payload string
    """
    
    # Conservative alphanumeric capacity (leaves safety margin)
    # Maps version -> ECC level -> max characters
    capacityTable = {
        1: {'L': 20, 'M': 16, 'Q': 13, 'H': 8},
        2: {'L': 38, 'M': 30, 'Q': 23, 'H': 16},
        3: {'L': 61, 'M': 48, 'Q': 38, 'H': 28},
        4: {'L': 90, 'M': 72, 'Q': 53, 'H': 40},
        5: {'L': 122, 'M': 97, 'Q': 69, 'H': 51},
        6: {'L': 154, 'M': 122, 'Q': 86, 'H': 67},
        7: {'L': 178, 'M': 142, 'Q': 100, 'H': 74},
        8: {'L': 221, 'M': 176, 'Q': 125, 'H': 97},
        9: {'L': 262, 'M': 209, 'Q': 151, 'H': 114},
        10: {'L': 311, 'M': 248, 'Q': 176, 'H': 139},
        11: {'L': 366, 'M': 292, 'Q': 207, 'H': 154},
        12: {'L': 428, 'M': 342, 'Q': 242, 'H': 180},
        13: {'L': 461, 'M': 368, 'Q': 260, 'H': 197},
        14: {'L': 523, 'M': 418, 'Q': 295, 'H': 223},
        15: {'L': 589, 'M': 470, 'Q': 333, 'H': 253},
    }
    
    # For versions > 15, estimate capacity based on version 15
    if targetVersion <= 15:
        maxCapacity = capacityTable[targetVersion][eccLevel]
    else:
        baseCapacity = capacityTable[15][eccLevel]
        # Approximate 12% capacity increase per version
        maxCapacity = int(baseCapacity + (targetVersion - 15) * (baseCapacity * 0.12))
    
    # Use 70% of capacity for safety, reserve space for prefix
    payloadLength = int(maxCapacity * 0.70) - 12
    payloadLength = max(3, payloadLength)  # Minimum 3 characters
    
    # Create payload with version and ECC identifier
    payload = f"V{targetVersion:02d}{eccLevel}:" + "A" * payloadLength
    
    return payload

def createQrCode(version, eccLevel='M', boxSize=10):
    """
    @brief Create QR code with specified version and ECC
    @details Generates a QR code image with forced version and error correction level
    @param version QR code version (1-40)
    @param eccLevel Error correction level ('L', 'M', 'Q', 'H')
    @param boxSize Size of each QR code module in pixels
    @return Tuple of (QR code image, payload string)
    """
    
    # Map ECC level characters to qrcode constants
    eccMap = {
        'L': qrcode.constants.ERROR_CORRECT_L,
        'M': qrcode.constants.ERROR_CORRECT_M,
        'Q': qrcode.constants.ERROR_CORRECT_Q,
        'H': qrcode.constants.ERROR_CORRECT_H
    }
    
    # Generate appropriate payload
    payload = generateTestPayload(version, eccLevel)
    
    # Create QR code with fixed version
    qr = qrcode.QRCode(
        version=version,
        error_correction=eccMap[eccLevel],
        box_size=boxSize,
        border=4,  # 4-module quiet zone (standard)
    )
    
    qr.add_data(payload)
    qr.make(fit=False)  # Don't auto-adjust version
    
    # Generate image
    img = qr.make_image(fill_color="black", back_color="white")
    
    return img, payload

def addLabel(img, text, subtext=""):
    """
    @brief Add label to QR code
    @details Adds text labels below the QR code image for identification
    @param img PIL Image object (QR code)
    @param text Main label text
    @param subtext Optional secondary text
    @return New PIL Image with labels added
    """
    # Convert to RGB if needed
    if img.mode != 'RGB':
        img = img.convert('RGB')
    
    # Calculate new image size with space for labels
    width, height = img.size
    newHeight = height + 90
    newImg = Image.new('RGB', (width, newHeight), 'white')
    newImg.paste(img, (0, 0))
    
    draw = ImageDraw.Draw(newImg)
    
    # Try to load TrueType font, fallback to default
    try:
        font = ImageFont.truetype("arial.ttf", 14)
        fontSmall = ImageFont.truetype("arial.ttf", 10)
    except:
        font = ImageFont.load_default()
        fontSmall = ImageFont.load_default()
    
    # Draw main label (centered)
    bbox = draw.textbbox((0, 0), text, font=font)
    textWidth = bbox[2] - bbox[0]
    textX = (width - textWidth) // 2
    draw.text((textX, height + 10), text, fill='black', font=font)
    
    # Draw subtext if provided (centered)
    if subtext:
        bbox2 = draw.textbbox((0, 0), subtext, font=fontSmall)
        textWidth2 = bbox2[2] - bbox2[0]
        textX2 = (width - textWidth2) // 2
        draw.text((textX2, height + 35), subtext, fill='gray', font=fontSmall)
    
    return newImg

def getUserInput():
    """
    @brief Get user preferences for QR generation
    @details Interactive prompts to configure version range and ECC levels
    @return Tuple of (minVersion, maxVersion, eccLevels list)
    """
    
    print("\n" + "="*60)
    print("QR Code Test Generator")
    print("="*60)
    
    # Get version range
    while True:
        try:
            minVersion = int(input("\nMinimum version (1-40): ").strip() or "1")
            maxVersion = int(input("Maximum version (1-40): ").strip() or "8")
            
            # Validate range
            if 1 <= minVersion <= maxVersion <= 40:
                break
            print("❌ Invalid range. Min must be ≤ Max, both between 1-40")
        except ValueError:
            print("❌ Please enter valid numbers")
    
    # Get ECC levels
    print("\nError Correction Levels:")
    print("  L = Low (7% recovery)")
    print("  M = Medium (15% recovery) - recommended")
    print("  Q = Quartile (25% recovery)")
    print("  H = High (30% recovery)")
    
    while True:
        eccInput = input("\nEnter ECC levels (e.g., 'M' or 'LMQ' or 'LMQH'): ").strip().upper()
        # Validate input contains only valid ECC characters
        if eccInput and all(c in 'LMQH' for c in eccInput):
            eccLevels = list(set(eccInput))  # Remove duplicates
            break
        print("❌ Invalid input. Use only L, M, Q, H")
    
    return minVersion, maxVersion, eccLevels

def main():
    """
    @brief Generate QR codes based on user input
    @details Main entry point - gets user preferences and generates all QR codes
    """
    
    # Get user preferences
    minVersion, maxVersion, eccLevels = getUserInput()
    
    # Calculate total number of codes to generate
    versionCount = maxVersion - minVersion + 1
    totalCodes = versionCount * len(eccLevels)
    
    # Display generation plan
    print(f"\n📊 Generating {totalCodes} QR codes:")
    print(f"   Versions: {minVersion}-{maxVersion} ({versionCount} versions)")
    print(f"   ECC Levels: {', '.join(sorted(eccLevels))} ({len(eccLevels)} levels)")
    
    # Confirm before proceeding
    proceed = input("\nProceed? (y/n): ").strip().lower()
    if proceed != 'y':
        print("Cancelled.")
        return
    
    # Create output directory structure
    outputDir = "qr-test-codes"
    os.makedirs(outputDir, exist_ok=True)
    
    # Create subdirectories for each ECC level
    for ecc in eccLevels:
        os.makedirs(f"{outputDir}/ECC-{ecc}", exist_ok=True)
    
    # ECC level descriptions for labels
    eccDescriptions = {
        'L': '7% recovery',
        'M': '15% recovery',
        'Q': '25% recovery',
        'H': '30% recovery'
    }
    
    print("\n" + "="*60)
    generated = 0
    
    # Generate codes for each ECC level
    for eccLevel in sorted(eccLevels):
        print(f"\nECC {eccLevel}: {eccDescriptions[eccLevel]}")
        
        # Generate codes for each version
        for version in range(minVersion, maxVersion + 1):
            # Calculate module size (17 + 4*version)
            moduleSize = 17 + (version * 4)
            
            # Auto-adjust box size based on version for readability
            if version <= 5:
                boxSize = 12
            elif version <= 10:
                boxSize = 10
            elif version <= 20:
                boxSize = 8
            else:
                boxSize = 6
            
            # Generate QR code
            img, payload = createQrCode(version, eccLevel, boxSize)
            
            # Add descriptive labels
            label = f"Version {version} | ECC {eccLevel} | {moduleSize}×{moduleSize}"
            subtext = f"{eccDescriptions[eccLevel]}"
            labeledImg = addLabel(img, label, subtext)
            
            # Save to appropriate subdirectory
            filename = f"{outputDir}/ECC-{eccLevel}/qr-v{version:02d}-ecc{eccLevel}.png"
            labeledImg.save(filename)
            
            generated += 1
            
            # Print progress every 5 versions or at end
            if version % 5 == 0 or version == maxVersion:
                print(f"  V{version:2d}: {moduleSize}×{moduleSize} modules")
    
    # Print summary
    print("\n" + "="*60)
    print(f"✓ Generated {generated} QR codes")
    print(f"✓ Saved to '{outputDir}/'")
    
    print("\n📁 Directory structure:")
    for ecc in sorted(eccLevels):
        print(f"   {outputDir}/ECC-{ecc}/ ({versionCount} codes)")

if __name__ == "__main__":
    main()
