@echo off
REM Pothole Guard - Real Model Setup Script
REM This script installs Python dependencies for TFLite inference

echo ============================================
echo Pothole Guard - Model Setup
echo ============================================
echo.

REM Check if Python is installed
python --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Python is not installed or not in PATH
    echo.
    echo Download Python from: https://www.python.org/downloads/
    echo Make sure to check "Add Python to PATH" during installation
    pause
    exit /b 1
)

echo ✓ Python found
python --version
echo.

REM Install required packages
echo Installing TensorFlow and dependencies...
echo This may take a few minutes...
echo.

pip install --upgrade pip
pip install tensorflow pillow opencv-python numpy

echo.
echo ============================================
echo ✓ Installation complete!
echo ============================================
echo.
echo Next steps:
echo.
echo 1. Add your TFLite model:
echo    - Place: p:\pothole_app\assets\models\best.tflite
echo.
echo 2. Start the backend:
echo    - cd p:\pothole_app\backend
echo    - node server.js
echo.
echo 3. Test via web page:
echo    - Open: file:///p:/pothole_app/web_test_detector.html
echo.
echo 4. Upload an image to see real detections!
echo.
pause
