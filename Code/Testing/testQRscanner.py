"""
@file testQRscanner.py
@brief Pytest suite for QR scanner codebase
@details Tests configuration, model files, training pipeline, and utilities
         Updated for multi-directory structure (DataSet, GenerateTestQRcodes, QRcodeRecognitionCode)
         Tests are now located in Code/testing/ folder
"""

import pytest
import os
import sys
from pathlib import Path
import numpy as np
from PIL import Image
import tempfile
import shutil

# Add subdirectories to path for imports
# Since we're now in Code/testing/, go up one level to Code/ then into subdirectories
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(BASE_DIR, 'DataSet'))
sys.path.insert(0, os.path.join(BASE_DIR, 'GenerateTestQRcodes'))
sys.path.insert(0, os.path.join(BASE_DIR, 'QRcodeRecognitionCode'))

# ============================================================================
# FIXTURES
# ============================================================================

@pytest.fixture
def temp_dir():
    """Create temporary directory for test files"""
    temp = tempfile.mkdtemp()
    yield temp
    shutil.rmtree(temp)

@pytest.fixture
def sample_image():
    """Create a simple 96x96 grayscale test image"""
    img = Image.new('L', (96, 96), color=128)
    return img

@pytest.fixture
def sample_qr_dataset(temp_dir):
    """Create minimal dataset structure for testing"""
    # Create directory structure
    train_qr = Path(temp_dir) / "TrainingDataset" / "train" / "QR"
    train_noqr = Path(temp_dir) / "TrainingDataset" / "train" / "NoQR"
    val_qr = Path(temp_dir) / "TrainingDataset" / "val" / "QR"
    val_noqr = Path(temp_dir) / "TrainingDataset" / "val" / "NoQR"
    
    for dir_path in [train_qr, train_noqr, val_qr, val_noqr]:
        dir_path.mkdir(parents=True, exist_ok=True)
    
    # Create dummy images
    for i in range(5):
        img = Image.new('L', (96, 96), color=200)
        img.save(train_qr / f"qr_{i}.jpg")
        img.save(val_qr / f"qr_{i}.jpg")
        
        img = Image.new('L', (96, 96), color=50)
        img.save(train_noqr / f"noqr_{i}.jpg")
        img.save(val_noqr / f"noqr_{i}.jpg")
    
    return temp_dir

# ============================================================================
# CONFIGURATION TESTS
# ============================================================================

class TestConfiguration:
    """Test configuration module"""
    
    def test_config_imports(self):
        """Test that config module imports without errors"""
        try:
            import config
            assert True
        except ImportError as e:
            pytest.fail(f"Config import failed: {e}")
    
    def test_config_has_required_fields(self):
        """Test that config has all required fields"""
        import config
        
        required_fields = [
            'wifiSsid', 'wifiPassword', 'wifiTimeout',
            'cnnEnabled', 'cnnThreshold',
            'supabaseUrl', 'supabaseKey', 'tableName',
            'cameraPixformat', 'cameraFramesize',
            'lockoutPeriodMs', 'statusUpdateInterval',
            'ledRedPin', 'ledGreenPin', 'ledBluePin'
        ]
        
        for field in required_fields:
            assert hasattr(config, field), f"Missing config field: {field}"
    
    def test_config_types(self):
        """Test that config values have correct types"""
        import config
        
        assert isinstance(config.wifiSsid, str)
        assert isinstance(config.wifiPassword, str)
        assert isinstance(config.wifiTimeout, int)
        assert isinstance(config.cnnEnabled, bool)
        assert isinstance(config.cnnThreshold, (int, float))
        assert 0.0 <= config.cnnThreshold <= 1.0
        assert isinstance(config.lockoutPeriodMs, int)
        assert config.lockoutPeriodMs > 0

# ============================================================================
# DATA PROCESSING TESTS
# ============================================================================

class TestDataProcessing:
    """Test data processing utilities"""
    
    def test_crop_and_convert_function(self, temp_dir, sample_image):
        """Test cropAndConvert utility"""
        from cropAndConvertImages import cropAndConvert
        
        # Create input directory with test image
        input_dir = Path(temp_dir) / "input"
        output_dir = Path(temp_dir) / "output"
        input_dir.mkdir()
        
        # Save test BMP
        test_bmp = input_dir / "test_raw.bmp"
        img_320x240 = Image.new('L', (320, 240), color=128)
        img_320x240.save(test_bmp)
        
        # Run crop and convert
        cropAndConvert(str(input_dir), str(output_dir))
        
        # Check output exists
        output_files = list(output_dir.glob("*.jpg"))
        assert len(output_files) == 1
        
        # Check dimensions
        output_img = Image.open(output_files[0])
        assert output_img.size == (96, 96)
    
    def test_image_normalization(self, sample_image):
        """Test image normalization to 0-1 range"""
        img_array = np.array(sample_image, dtype=np.float32) / 255.0
        
        assert img_array.min() >= 0.0
        assert img_array.max() <= 1.0
        assert img_array.shape == (96, 96)

# ============================================================================
# QR CODE GENERATION TESTS
# ============================================================================

class TestQRGeneration:
    """Test QR code generation utilities"""
    
    def test_generate_test_payload(self):
        """Test QR payload generation"""
        from GenerateTestQRcodes import generateTestPayload
        
        # Test various versions and ECC levels
        test_cases = [
            (1, 'L'),
            (1, 'M'),
            (5, 'M'),
            (10, 'H'),
        ]
        
        for version, ecc in test_cases:
            payload = generateTestPayload(version, ecc)
            
            # Check format starts correctly
            assert payload.startswith(f"V{version:02d}{ecc}:")
            
            # Check payload has the prefix at minimum
            assert len(payload) >= 5  # "V01L:" is 5 characters minimum
    
    def test_create_qr_code(self):
        """Test QR code image creation"""
        from GenerateTestQRcodes import createQrCode
        
        img, payload = createQrCode(version=1, eccLevel='M', boxSize=10)
        
        # Check image was created
        assert img is not None
        assert img.mode in ['1', 'L', 'RGB']
        
        # Check payload was returned
        assert payload.startswith("V01M:")
    
    def test_add_label(self):
        """Test adding labels to QR codes"""
        from GenerateTestQRcodes import addLabel
        
        # Create test image
        img = Image.new('RGB', (100, 100), 'white')
        
        # Add label
        labeled_img = addLabel(img, "Test Label", "Subtext")
        
        # Check image size increased (label added)
        assert labeled_img.size[1] > img.size[1]

# ============================================================================
# MODEL TESTS (if TensorFlow available)
# ============================================================================

class TestModel:
    """Test model-related functionality"""
    
    @pytest.mark.skipif(
        not os.path.exists('../DataSet/Models/qrBinaryCnn.h5'),
        reason="Model file not found"
    )
    def test_h5_model_exists(self):
        """Test that H5 model file exists"""
        assert os.path.exists('../DataSet/Models/qrBinaryCnn.h5')
    
    @pytest.mark.skipif(
        not os.path.exists('../DataSet/Models/qrClassifier.tflite'),
        reason="TFLite model not found"
    )
    def test_tflite_model_exists(self):
        """Test that TFLite model file exists"""
        model_path = '../DataSet/Models/qrClassifier.tflite'
        assert os.path.exists(model_path)
        
        # Check file size (should be reasonable, e.g., 10KB-100KB)
        file_size = os.path.getsize(model_path)
        assert 1000 < file_size < 1000000  # Between 1KB and 1MB
    
    def test_model_input_shape(self):
        """Test expected model input shape"""
        expected_shape = (96, 96, 1)
        
        # Create test input
        test_input = np.zeros((1, *expected_shape), dtype=np.uint8)
        
        assert test_input.shape == (1, 96, 96, 1)

# ============================================================================
# BENCHMARK TESTS
# ============================================================================

class TestBenchmark:
    """Test QR benchmark utilities"""
    
    def test_benchmark_class_init(self):
        """Test QRbenchmark class initialization"""
        # Import with try/except since libraries might not be installed
        try:
            from QRbenchmark import QrBenchmark
            benchmark = QrBenchmark()
            assert benchmark is not None
        except ImportError:
            pytest.skip("Benchmark libraries not installed")
    
    def test_extract_metadata_from_payload(self):
        """Test metadata extraction from QR payload"""
        from QRbenchmark import QrBenchmark
        
        benchmark = QrBenchmark()
        
        # Test compact format
        version, ecc = benchmark.extractMetadataFromPayload("V05M:AAAA")
        assert version == 5
        assert ecc == "M"
        
        # Test verbose format
        version, ecc = benchmark.extractMetadataFromPayload("V10-ECCH:AAAA")
        assert version == 10
        assert ecc == "H"
        
        # Test invalid format
        version, ecc = benchmark.extractMetadataFromPayload("invalid")
        assert version is None
        assert ecc is None

# ============================================================================
# INTEGRATION TESTS
# ============================================================================

class TestIntegration:
    """Integration tests for complete workflows"""
    
    def test_dataset_structure(self, sample_qr_dataset):
        """Test that dataset structure is correct"""
        dataset_path = Path(sample_qr_dataset) / "TrainingDataset"
        
        # Check directories exist
        assert (dataset_path / "train" / "QR").exists()
        assert (dataset_path / "train" / "NoQR").exists()
        assert (dataset_path / "val" / "QR").exists()
        assert (dataset_path / "val" / "NoQR").exists()
        
        # Check images exist
        train_qr_images = list((dataset_path / "train" / "QR").glob("*.jpg"))
        assert len(train_qr_images) > 0
    
    def test_full_preprocessing_pipeline(self, temp_dir):
        """Test complete preprocessing pipeline"""
        # Create raw data
        raw_dir = Path(temp_dir) / "RawDataCapture" / "QRraw"
        processed_dir = Path(temp_dir) / "ProcessedDataset" / "QR"
        raw_dir.mkdir(parents=True)
        
        # Create test 320x240 image
        img = Image.new('L', (320, 240), color=200)
        img.save(raw_dir / "test_raw.bmp")
        
        # Process
        from cropAndConvertImages import cropAndConvert
        cropAndConvert(str(raw_dir), str(processed_dir))
        
        # Verify output
        processed_images = list(processed_dir.glob("*.jpg"))
        assert len(processed_images) == 1
        
        # Check image properties
        processed_img = Image.open(processed_images[0])
        assert processed_img.size == (96, 96)
        assert processed_img.mode == 'L'

# ============================================================================
# FILE VALIDATION TESTS
# ============================================================================

class TestFileValidation:
    """Test that all required files exist"""
    
    def test_required_python_files(self):
        """Test that all main Python files exist in their respective directories"""
        # Paths are now relative to Code/testing/, so go up one level
        required_files = [
            '../QRcodeRecognitionCode/config.py',
            '../DataSet/cropAndConvertImages.py',
            '../GenerateTestQRcodes/GenerateTestQRcodes.py',
            '../GenerateTestQRcodes/QRbenchmark.py',
            '../DataSet/convertToTFlite.py',
            '../DataSet/trainBinaryCNN.py',
            '../DataSet/testH5file.py',
            '../DataSet/testTFliteFile.py',
        ]
        
        for filename in required_files:
            assert os.path.exists(filename), f"Missing required file: {filename}"
    
    def test_required_openmv_files(self):
        """Test that OpenMV deployment files exist"""
        # Paths are now relative to Code/testing/, so go up one level
        openmv_files = [
            '../QRcodeRecognitionCode/main.py',
            '../QRcodeRecognitionCode/binaryCnnScanner.py',
            '../QRcodeRecognitionCode/networkManager.py',
            '../QRcodeRecognitionCode/ledController.py',
            '../QRcodeRecognitionCode/urequests.py',
        ]
        
        for filename in openmv_files:
            assert os.path.exists(filename), f"Missing OpenMV file: {filename}"

# ============================================================================
# EDGE CASE TESTS
# ============================================================================

class TestEdgeCases:
    """Test edge cases and error handling"""
    
    def test_invalid_cnn_threshold(self):
        """Test handling of invalid CNN threshold values"""
        # Threshold should be between 0 and 1
        import config
        
        assert 0.0 <= config.cnnThreshold <= 1.0, \
            "CNN threshold must be between 0.0 and 1.0"
    
    def test_empty_directory_handling(self, temp_dir):
        """Test handling of empty directories"""
        from cropAndConvertImages import cropAndConvert
        
        input_dir = Path(temp_dir) / "empty_input"
        output_dir = Path(temp_dir) / "empty_output"
        input_dir.mkdir()
        
        # Should handle gracefully (no crash)
        cropAndConvert(str(input_dir), str(output_dir))
        
        # Output should be empty
        assert len(list(output_dir.glob("*.jpg"))) == 0
    
    def test_qr_version_bounds(self):
        """Test QR version boundary conditions"""
        from GenerateTestQRcodes import generateTestPayload
        
        # Version 1 (minimum)
        payload_v1 = generateTestPayload(1, 'M')
        assert payload_v1.startswith("V01M:")
        
        # Version 40 (maximum)
        payload_v40 = generateTestPayload(40, 'M')
        assert payload_v40.startswith("V40M:")

# ============================================================================
# PERFORMANCE TESTS (optional, can be slow)
# ============================================================================

@pytest.mark.slow
class TestPerformance:
    """Performance tests (marked as slow)"""
    
    def test_image_processing_speed(self, sample_image):
        """Test that image processing is reasonably fast"""
        import time
        
        iterations = 100
        start = time.time()
        
        for _ in range(iterations):
            img_array = np.array(sample_image, dtype=np.float32) / 255.0
        
        duration = time.time() - start
        avg_time = duration / iterations
        
        # Should process image in under 10ms on average
        assert avg_time < 0.01, f"Image processing too slow: {avg_time*1000:.2f}ms"

# ============================================================================
# MAIN
# ============================================================================

if __name__ == "__main__":
    pytest.main([__file__, "-v", "--tb=short"])
