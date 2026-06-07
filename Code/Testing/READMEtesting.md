# Testing Guide

Simple pytest setup for the QR Scanner codebase with GitHub Actions automation.

## Quick Start

### 1. Install Test Dependencies

```bash
cd Code/Testing
pip install -r requirements-test.txt
```

### 2. Run Tests

```bash
# From Code/Testing directory
cd Code/Testing

# Run all tests
pytest

# Run with verbose output
pytest -v

# Run specific test file
pytest testQRscanner.py

# Run specific test class
pytest testQRscanner.py::TestConfiguration

# Run specific test
pytest testQRscanner.py::TestConfiguration::test_config_imports
```

### 3. Run Tests with Coverage

```bash
# Generate coverage report (from Code/Testing directory)
pytest --cov=.. --cov-report=html --cov-report=term

# View coverage report
open htmlcov/index.html  # macOS
xdg-open htmlcov/index.html  # Linux
```

## Test Categories

### Fast Tests (default)
```bash
pytest -m "not slow"
```

### Slow Tests
```bash
pytest -m "slow"
```

### Integration Tests
```bash
pytest -m "integration"
```

### All Tests
```bash
pytest
```

## GitHub Actions

The test suite runs automatically on:
- **Push** to `main` or `develop` branches
- **Pull requests** to `main` or `develop` branches

### Workflow Details

- **Python version:** 3.11
- **OS:** Ubuntu latest
- **Coverage:** HTML reports uploaded as artifacts on PRs
- **Working directory:** `Code/Testing`

### Setup GitHub Actions

1. Ensure `.github/workflows/test.yml` (or `GitHubActionsTestsCases.yml`) is in your repository
2. Push to GitHub
3. Tests run automatically on every push/PR

### Optional: Add Status Badge

Add to your README.md:
```markdown
![Tests](https://github.com/YOUR_USERNAME/YOUR_REPO/workflows/QR%20Scanner%20Tests/badge.svg)
```

## Directory Structure

```
YourRepo/
├── .github/
│   └── workflows/
│       └── test.yml (or GitHubActionsTestsCases.yml)
├── Code/
│   ├── DataSet/
│   │   ├── cropAndConvertImages.py
│   │   ├── convertToTFlite.py
│   │   ├── trainBinaryCNN.py
│   │   ├── testH5file.py
│   │   ├── testTFliteFile.py
│   │   └── Models/
│   │       ├── qrBinaryCnn.h5
│   │       └── qrClassifier.tflite
│   ├── GenerateTestQRcodes/
│   │   ├── GenTestQRcodes.py
│   │   └── QRbenchmark.py
│   ├── QRcodeRecognitionCode/
│   │   ├── config.py
│   │   ├── main.py
│   │   ├── binaryCnnScanner.py
│   │   ├── networkManager.py
│   │   ├── ledController.py
│   │   └── urequests.py
│   └── Testing/
│       ├── testQRscanner.py
│       ├── pytest.ini
│       ├── requirements-test.txt
│       └── README_Testing.md (this file)
```

## Test Structure

```
testQRscanner.py
├── TestConfiguration       # Config validation
├── TestDataProcessing     # Image processing utilities
├── TestQRGeneration       # QR code generation
├── TestModel              # Model file validation
├── TestBenchmark          # Benchmark utilities
├── TestIntegration        # End-to-end workflows
├── TestFileValidation     # Required files check
├── TestEdgeCases          # Error handling
└── TestPerformance        # Speed tests (slow)
```

## What Gets Tested

✅ **Configuration**
- All config fields exist
- Correct data types
- Valid value ranges

✅ **Data Processing**
- Image cropping (320x240 → 96x96)
- Format conversion (BMP → JPG)
- Normalization (0-255 → 0-1)

✅ **QR Code Generation**
- Payload generation
- QR code creation
- Label addition

✅ **Model Files**
- H5 model exists
- TFLite model exists
- Reasonable file sizes

✅ **Benchmarking**
- Metadata extraction
- Payload parsing

✅ **Integration**
- Dataset structure
- Complete preprocessing pipeline

✅ **File Validation**
- All required files exist
- OpenMV files present

✅ **Edge Cases**
- Invalid thresholds
- Empty directories
- Boundary conditions

## Local Testing Commands

**Important:** Always run tests from the `Code/Testing` directory!

### Minimal test run (fast)
```bash
cd Code/Testing
pytest -v -m "not slow" --tb=short
```

### Full test run with coverage
```bash
cd Code/Testing
pytest --cov=.. --cov-report=html --cov-report=term
```

### Test specific functionality
```bash
# Test only configuration
pytest -k "config"

# Test only data processing
pytest -k "processing"

# Test only QR generation
pytest -k "qr"
```

## How Tests Find Modules

The test suite uses dynamic path resolution to find modules in the parent `Code` directory:

```python
# testQRscanner.py automatically adds these paths:
CODE_DIR/DataSet/
CODE_DIR/GenerateTestQRcodes/
CODE_DIR/QRcodeRecognitionCode/
```

This means tests will:
- ✅ Find modules correctly when run from `Code/Testing`
- ✅ Skip gracefully if modules don't exist yet
- ✅ Work in both local and CI/CD environments

## CI/CD Integration

### Prerequisites

Your repository should have:
```
.github/workflows/test.yml           # GitHub Actions workflow
Code/Testing/pytest.ini              # Pytest configuration
Code/Testing/requirements-test.txt   # Test dependencies
Code/Testing/testQRscanner.py        # Test suite
```

### GitHub Actions Workflow

The workflow automatically:
1. Checks out your code
2. Sets up Python 3.11
3. Installs system dependencies (libzbar0)
4. Installs Python dependencies
5. Runs tests from `Code/Testing` directory
6. Generates coverage reports on PRs

### Environment Variables (Optional)

For Supabase tests (if needed):
```yaml
# Add to GitHub Secrets
SUPABASE_URL: your-project.supabase.co
SUPABASE_KEY: your-key
```

Then use in tests:
```python
import os
supabase_url = os.getenv('SUPABASE_URL')
```

## Graceful Test Skipping

Tests now skip gracefully when modules aren't available:

```python
# If module doesn't exist, test is skipped with informative message
def test_qr_generation(self):
    try:
        from GenTestQRcodes import generateTestPayload
    except ImportError:
        pytest.skip("GenTestQRcodes module not found")
    # ... rest of test
```

This means:
- ✅ Tests won't fail if you're still developing modules
- ✅ Clear skip messages explain what's missing
- ✅ Easy to see progress as you add modules

## Troubleshooting

### "No module named 'config'" or similar
**Solution:** Ensure you're running tests from the `Code/Testing` directory
```bash
cd Code/Testing
pytest
```

The test file automatically resolves paths to parent modules.

### "libzbar.so.0: cannot open shared object file"
**Solution:** Install system dependencies
```bash
# Ubuntu/Debian
sudo apt-get install libzbar0

# macOS
brew install zbar
```

### "No tests found"
**Solution:** Check test discovery
```bash
cd Code/Testing
pytest --collect-only
```

### Tests fail on imports even from correct directory
**Solution:** Verify your directory structure matches the expected layout
```bash
# From repository root
ls Code/DataSet/
ls Code/GenerateTestQRcodes/
ls Code/QRcodeRecognitionCode/
ls Code/Testing/
```

### GitHub Actions failing
**Solution:** Check these common issues:
1. Workflow file is in `.github/workflows/`
2. `working-directory: ./Code/Testing` is set correctly
3. All dependencies are in `requirements-test.txt`
4. Branch names match (main/develop)

## Best Practices

1. **Always run from Code/Testing directory**
   ```bash
   cd Code/Testing
   pytest -v -m "not slow"
   ```

2. **Check coverage regularly**
   ```bash
   pytest --cov=.. --cov-report=term
   ```
   Aim for >80% coverage

3. **Test before committing**
   ```bash
   # Quick test run
   pytest -v -m "not slow" --tb=short
   ```

4. **Keep tests fast**
   - Mark slow tests with `@pytest.mark.slow`
   - Use mocks for external dependencies
   - Keep test data minimal

5. **Write descriptive test names**
   ```python
   def test_cnn_threshold_validation():  # Good
   def test_1():                          # Bad
   ```

## Adding New Tests

1. Add test function to appropriate class in `testQRscanner.py`
2. Use descriptive name starting with `test_`
3. Add docstring explaining what's tested
4. Wrap imports in try/except for graceful skipping
5. Run locally to verify
6. Commit and push (CI runs automatically)

Example:
```python
class TestMyFeature:
    """Test my new feature"""
    
    def test_feature_works_correctly(self):
        """Test that feature produces expected output"""
        try:
            from myModule import myFeature
        except ImportError:
            pytest.skip("myModule not found")
        
        result = myFeature()
        assert result == expected_value
```

## Coverage Goals

Target coverage by module:
- `config.py`: 100%
- `cropAndConvertImages.py`: >90%
- `GenTestQRcodes.py`: >80%
- `QRbenchmark.py`: >70%
- Overall: >80%

## Test Results Interpretation

When you run `pytest -v`, you'll see:
- ✅ **PASSED**: Test ran successfully
- ⏭️ **SKIPPED**: Module not found (this is OK during development)
- ❌ **FAILED**: Actual test failure (needs attention)

Example output:
```
testQRscanner.py::TestConfiguration::test_config_imports PASSED      [4%]
testQRscanner.py::TestQRGeneration::test_create_qr_code SKIPPED     [28%]

14 passed, 7 skipped in 0.37s
```

This shows 14 tests are working, 7 are waiting for modules to be added.

## Continuous Improvement

- Review test failures in GitHub Actions
- Add tests for bugs before fixing them
- Keep test suite fast (<60 seconds)
- Update tests when adding features
- Remove obsolete tests
- Aim to reduce skipped tests over time

## Resources

- [pytest documentation](https://docs.pytest.org/)
- [pytest-cov plugin](https://pytest-cov.readthedocs.io/)
- [GitHub Actions docs](https://docs.github.com/en/actions)
- [Python testing best practices](https://docs.python-guide.org/writing/tests/)

## Quick Reference Card

```bash
# From repository root, navigate to tests
cd Code/Testing

# Run all tests
pytest -v

# Run fast tests only
pytest -v -m "not slow"

# Run with coverage
pytest --cov=.. --cov-report=html

# Test specific module
pytest -k "config"

# See what tests are available
pytest --collect-only

# See detailed output
pytest -vv

# Stop at first failure
pytest -x
```
