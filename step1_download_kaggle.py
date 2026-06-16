#!/usr/bin/env python3
"""
Step 1: Setup Kaggle credentials and download
Step 2: Train YOLOv8 for 100 epochs
"""

import os
import sys
from pathlib import Path

print("=" * 80)
print("KAGGLE POTHOLE DATASET DOWNLOAD & YOLOv8 TRAINING")
print("=" * 80)

print("\n[STEP 1] Checking Kaggle Setup...")

kaggle_json = Path.home() / ".kaggle" / "kaggle.json"

if not kaggle_json.exists():
    print("""
[ERROR] Kaggle credentials not found!

Setup Instructions:
1. Go to: https://www.kaggle.com/settings/account
2. Scroll down and click "Create New API Token"
3. Save the kaggle.json file
4. Move to: %USERPROFILE%\\.kaggle\\kaggle.json
5. Run this script again
""")
    sys.exit(1)

print("[OK] Kaggle credentials found")

print("\n[STEP 2] Installing kaggle package...")
os.system("pip install kaggle -q")

print("\n[STEP 3] Downloading dataset...")
print("         Dataset: pothole-detection by andrewmvd")
print("         Downloading to: pothole_dataset_raw/\n")

# Download
os.system("kaggle datasets download -d andrewmvd/pothole-detection -q")

print("\n[STEP 4] Extracting dataset...")
os.system("powershell -Command \"Expand-Archive -Path andrewmvd-pothole-detection.zip -DestinationPath pothole_dataset_raw -Force\"")

dataset_path = Path("pothole_dataset_raw")
if dataset_path.exists():
    print(f"[OK] Dataset extracted to: {dataset_path}")
    
    # List contents
    import subprocess
    result = subprocess.run(["powershell", "-Command", 
                            f"Get-ChildItem '{dataset_path}' -Recurse | Measure-Object | Select-Object -ExpandProperty Count"],
                           capture_output=True, text=True)
    print(f"     Total files: {result.stdout.strip()}")
else:
    print("[ERROR] Extraction failed!")
    sys.exit(1)

print("\n" + "=" * 80)
print("NEXT: Run training script")
print("=" * 80)
print("""
After dataset download completes, run:

    python train_yolo_pothole.py

This will:
1. Convert dataset to YOLO format
2. Train YOLOv8s for 100 epochs
3. Convert to TFLite
4. Copy to assets/models/
""")
