# GitHub Actions CI/CD Setup for QR Scanner Tests

This guide explains how to set up and use the GitHub Actions workflow for automated testing of your QR Scanner project.

## 📁 Directory Structure

```
ML26-07-QR-Code-Recognition-with-an-Arduino-Portenta-H7/  (repository root)
├── .github/
│   └── workflows/
│       └── READMEGitHubActions.md
│       └── GitHubActionsTestsCases.yml    # ← GitHub Actions workflow
├── Code/
│   ├── DataSet/
│   │   ├── cropAndConvertImages.py
│   │   └── ...
│   ├── GenerateTestQRcodes/
│   │   ├── GenTestQRcodes.py
│   │   └── QRbenchmark.py
│   ├── QRcodeRecognitionCode/
│   │   ├── config.py
│   │   └── ...
│   └── Testing/
│       ├── testQRscanner.py
│       ├── pytest.ini
│       ├── requirements-test.txt
│       └── README_Testing.md
```

## 🚀 Setup Instructions

### Step 1: Navigate to Repository Root

```bash
# Go to your repository root (one level up from Code/)
cd /path/to/ML26-07-QR-Code-Recognition-with-an-Arduino-Portenta-H7
```

### Step 2: Create Testing Directory

```bash
# Create testing directory inside Code/
mkdir -p Code/testing
```

### Step 3: Move Test Files to Testing Folder

```bash
# Move all testing files to the new testing/ directory
mv Code/testQRscanner.py Code/testing/
mv Code/pytest.ini Code/testing/
mv Code/requirements-test.txt Code/testing/
mv Code/README_Testing.md Code/testing/
```

### Step 4: Create GitHub Actions Directory

```bash
# Create .github/workflows directory at REPO ROOT
mkdir -p .github/workflows
```

### Step 5: Copy Workflow File

```bash
# Copy the workflow file to the correct location
cp Code/testing/GitHubActionsTestsCases.yml .github/workflows/GitHubActionsTestsCases.yml
```

### Step 6: Verify Structure

```bash
# From repo root, verify the structure
tree -L 3 -a .github

# Should show:
# .github/
# └── workflows/
#     └── GitHubActionsTestsCases.yml

tree -L 2 Code/testing

# Should show:
# Code/testing/
# ├── testQRscanner.py
# ├── pytest.ini
# ├── requirements-test.txt
# └── README_Testing.md
```

## 📝 Workflow File Content

Save this as `.github/workflows/GitHubActionsTestsCases.yml` at **repository root**:

```yaml
name: GitHub Actions Tests Cases

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  test:
    runs-on: ubuntu-latest
    
    strategy:
      matrix:
        python-version: ['3.8', '3.9', '3.10', '3.11']
    
    steps:
    - name: Checkout code
      uses: actions/checkout@v3
    
    - name: Set up Python ${{ matrix.python-version }}
      uses: actions/setup-python@v4
      with:
        python-version: ${{ matrix.python-version }}
    
    - name: Install system dependencies
      run: |
        sudo apt-get update
        sudo apt-get install -y libzbar0 libgl1-mesa-glx
    
    - name: Install Python dependencies
      working-directory: ./Code/testing
      run: |
        python -m pip install --upgrade pip
        pip install -r requirements-test.txt
    
    - name: Run tests (excluding slow tests)
      working-directory: ./Code/testing
      run: |
        pytest -v -m "not slow" --tb=short
    
    - name: Run tests with coverage
      working-directory: ./Code/testing
      run: |
        pytest --cov=.. --cov-report=xml --cov-report=term -m "not slow"
    
    - name: Upload coverage to Codecov
      uses: codecov/codecov-action@v3
      with:
        file: ./Code/testing/coverage.xml
        fail_ci_if_error: false
```

## 🔑 Key Changes from Original

The workflow now includes `working-directory: ./Code/testing` for all test-related steps:

```yaml
- name: Install Python dependencies
  working-directory: ./Code/testing        # ← Navigate to Code/testing/ directory
  run: |
    pip install -r requirements-test.txt

- name: Run tests
  working-directory: ./Code/testing        # ← Run tests from Code/testing/ directory
  run: |
    pytest -v
```

This tells GitHub Actions to:
1. Check out the entire repository
2. Change to the `Code/testing/` directory before running tests
3. Find `testQRscanner.py`, `pytest.ini`, etc. in the `Code/testing/` directory

## ✅ Testing Locally Before Pushing

Before pushing to GitHub, test locally from repo root:

```bash
# From repository root
cd ML26-07-QR-Code-Recognition-with-an-Arduino-Portenta-H7

# Simulate GitHub Actions (run from repo root but test in Code/testing/)
cd Code/testing
pytest -v
cd ../..
```

## 🎯 Quick Setup Script

Create this as `setup_testing_folder.sh` in your **repository root**:

```bash
#!/bin/bash
# Run from repository root

echo "Setting up testing folder structure..."

# Ensure we're at repo root
if [ ! -d "Code" ]; then
    echo "❌ Error: Code/ directory not found."
    echo "Please run this script from repository root."
    exit 1
fi

# Create testing directory
mkdir -p Code/testing

# Check if files exist in Code/ and move them
if [ -f "Code/testQRscanner.py" ]; then
    echo "📦 Moving test files to Code/testing/"
    mv Code/testQRscanner.py Code/testing/
    mv Code/pytest.ini Code/testing/ 2>/dev/null
    mv Code/requirements-test.txt Code/testing/ 2>/dev/null
    mv Code/README_Testing.md Code/testing/ 2>/dev/null
fi

# Create .github/workflows directory
mkdir -p .github/workflows

# Create workflow file
cat > .github/workflows/GitHubActionsTestsCases.yml << 'EOF'
name: GitHub Actions Tests Cases

on:
  push:
    branches: [ main, develop ]
  pull_request:
    branches: [ main, develop ]

jobs:
  test:
    runs-on: ubuntu-latest
    
    strategy:
      matrix:
        python-version: ['3.8', '3.9', '3.10', '3.11']
    
    steps:
    - name: Checkout code
      uses: actions/checkout@v3
    
    - name: Set up Python ${{ matrix.python-version }}
      uses: actions/setup-python@v4
      with:
        python-version: ${{ matrix.python-version }}
    
    - name: Install system dependencies
      run: |
        sudo apt-get update
        sudo apt-get install -y libzbar0 libgl1-mesa-glx
    
    - name: Install Python dependencies
      working-directory: ./Code/testing
      run: |
        python -m pip install --upgrade pip
        pip install -r requirements-test.txt
    
    - name: Run tests (excluding slow tests)
      working-directory: ./Code/testing
      run: |
        pytest -v -m "not slow" --tb=short
    
    - name: Run tests with coverage
      working-directory: ./Code/testing
      run: |
        pytest --cov=.. --cov-report=xml --cov-report=term -m "not slow"
    
    - name: Upload coverage to Codecov
      uses: codecov/codecov-action@v3
      with:
        file: ./Code/testing/coverage.xml
        fail_ci_if_error: false
EOF

echo "✅ Testing folder structure created!"
echo ""
echo "Structure:"
echo "  Code/testing/"
echo "    ├── testQRscanner.py"
echo "    ├── pytest.ini"
echo "    ├── requirements-test.txt"
echo "    └── README_Testing.md"
echo ""
echo "  .github/workflows/"
echo "    └── GitHubActionsTestsCases.yml"
echo ""
echo "Next steps:"
echo "1. cd Code/testing"
echo "2. pytest -v  # Test locally"
echo "3. cd ../.."
echo "4. git add Code/testing/ .github/workflows/"
echo "5. git commit -m 'Reorganize tests into Code/testing/ folder'"
echo "6. git push"
```

Make it executable and run:

```bash
chmod +x setup_testing_folder.sh
./setup_testing_folder.sh
```

## 🔍 Verify Setup

After setup, verify with:

```bash
# From repo root
ls -la .github/workflows/
# Should show: GitHubActionsTestsCases.yml

# Verify testing folder
ls -la Code/testing/
# Should show: testQRscanner.py, pytest.ini, requirements-test.txt, README_Testing.md

# Verify no test files in Code/ root
ls Code/*.py | grep test
# Should show nothing
```

## 🚀 Push to GitHub

```bash
# From repository root
git add Code/testing/ .github/workflows/GitHubActionsTestsCases.yml
git commit -m "Reorganize tests into Code/testing/ folder"
git push
```

## 📊 View Test Results

After pushing:
1. Go to your GitHub repository
2. Click **Actions** tab
3. See your workflow running
4. View test results and coverage

## 🏷️ Add Status Badge (Optional)

Add to your main `README.md`:

```markdown
![Tests](https://github.com/YOUR_USERNAME/ML26-07-QR-Code-Recognition-with-an-Arduino-Portenta-H7/workflows/GitHub%20Actions%20Tests%20Cases/badge.svg)
```

## 🐛 Troubleshooting

### Tests don't run on GitHub
- ✅ Check `.github/workflows/GitHubActionsTestsCases.yml` is at **repository root**, not in `Code/`
- ✅ Check workflow file syntax (YAML is strict about indentation)
- ✅ Check branch names match (`main` or `master`?)

### Tests pass locally but fail on GitHub
- ✅ Check `working-directory: ./Code/testing` is in all test steps
- ✅ Check all dependencies are listed in `requirements-test.txt`
- ✅ Check file paths in `testQRscanner.py` use `../` to access parent directories

### Import errors in tests
- ✅ Verify `testQRscanner.py` has correct path setup:
  ```python
  BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
  sys.path.insert(0, os.path.join(BASE_DIR, 'DataSet'))
  ```
- ✅ Check that Code/ structure has DataSet/, GenTestQRcodes/, QRcodeRecognitionCode/

### Workflow not triggering
- ✅ Check you're pushing to `main` or `develop` branch
- ✅ Check `.github/workflows/GitHubActionsTestsCases.yml` exists at repo root
- ✅ Check file is named correctly (not `test.yaml` or `tests.yml`)

## 📝 Important Path Changes

Since tests are now in `Code/testing/`, all relative paths have changed:

**Old (tests in Code/):**
```python
# config.py was in same parent directory
import config

# Model was in DataSet/Models/
'DataSet/Models/qrBinaryCnn.h5'
```

**New (tests in Code/testing/):**
```python
# config.py is now in ../QRcodeRecognitionCode/
# But we add parent dirs to sys.path so imports work the same
import config  # Still works!

# Model is now in ../DataSet/Models/
'../DataSet/Models/qrBinaryCnn.h5'
```

The updated `testQRscanner.py` handles this with:
```python
BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(BASE_DIR, 'DataSet'))
sys.path.insert(0, os.path.join(BASE_DIR, 'GenTestQRcodes'))
sys.path.insert(0, os.path.join(BASE_DIR, 'QRcodeRecognitionCode'))
```
