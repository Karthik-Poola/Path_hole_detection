#!/usr/bin/env python3
"""
Quick script: Download Kaggle pothole dataset and train YOLOv8 (100 epochs)
No additional dependencies needed beyond what's already installed
"""

import os
import sys
import subprocess

print("=" * 80)
print("POTHOLE DETECTION: YOLOv8 Training (100 EPOCHS)")
print("=" * 80)

print("\n[1] Installing Kaggle CLI...")
os.system("python -m pip install kaggle -q")

print("\n[2] Checking for Kaggle credentials...")
home = os.path.expanduser("~")
kaggle_json = os.path.join(home, ".kaggle", "kaggle.json")

if not os.path.exists(kaggle_json):
    print(f"\n[ERROR] Kaggle credentials missing!")
    print(f"Need: {kaggle_json}")
    print("""
SETUP:
1. Go to: https://www.kaggle.com/settings/account
2. Scroll to 'API' section
3. Click 'Create New Token'
4. This downloads kaggle.json
5. Place in: %USERPROFILE%\\.kaggle\\
6. Run this script again
""")
    input("Press Enter after setup...")
else:
    print("[OK] Kaggle credentials found!")

print("\n[3] Downloading pothole dataset from Kaggle...")
print("    Dataset: andrewmvd/pothole-detection")
print("    Size: ~100MB")
print("    This will take 3-5 minutes...\n")

# Download
ret = os.system("kaggle datasets download -d andrewmvd/pothole-detection --unzip")

if ret == 0:
    print("\n[OK] Dataset downloaded!")
    
    print("\n[4] Preparing for YOLOv8 training...")
    print("    This will:")
    print("    - Convert dataset to YOLO format")
    print("    - Train YOLOv8s for 100 epochs")  
    print("    - Convert to TFLite format")
    print("    - Install to assets/models/\n")
    
    # Run training
    ret = os.system("cd p:\\pothole_app && python train_yolo_pothole.py")
    
    if ret == 0:
        print("\n" + "=" * 80)
        print("✅ TRAINING COMPLETE!")
        print("=" * 80)
        print("\nNext step: Restart backend and test detection")
        print("  cd backend && node server.js")
    else:
        print("\n[ERROR] Training pipeline failed")
else:
    print("\n[ERROR] Dataset download failed")
    print("Troubleshooting:")
    print("- Check internet connection")
    print("- Verify Kaggle credentials")
    print("- Try manual download from Kaggle website")
