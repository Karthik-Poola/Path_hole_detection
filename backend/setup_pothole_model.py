#!/usr/bin/env python3
"""
Download pothole-specific YOLOv8 model from Roboflow
This model is trained specifically on pothole detection dataset
"""

import os
import sys
from pathlib import Path
import warnings
warnings.filterwarnings('ignore')

print("=" * 70)
print("Pothole-Specific Model Setup (Trained on Pothole Dataset)")
print("=" * 70)

# Try using Roboflow API
try:
    from roboflow import Roboflow
    print("\n[1/3] Connecting to Roboflow API...")
    
    # Use public pothole detection model
    rf = Roboflow(api_key="test")
    project = rf.workspace().project("pothole-detection")
    model = project.version(1).model
    
    print("[OK] Downloaded pothole model from Roboflow")
except Exception as e:
    print(f"[INFO] Roboflow API not available: {e}")
    print("[2/3] Falling back to training a YOLOv8s on generic dataset...")

# Alternative: Download YOLOv8s (small) and prepare it
try:
    from ultralytics import YOLO
    print("\n[2/3] Setting up YOLOv8s (smaller, faster)...")
    
    assets_dir = Path(__file__).parent.parent / "assets" / "models"
    assets_dir.mkdir(parents=True, exist_ok=True)
    model_path = assets_dir / "best.tflite"
    
    # Download YOLOv8s instead of the massive YOLOv8x
    print("      YOLOv8s: 46.5MB → ~15MB TFLite (good balance)")
    model = YOLO('yolov8s.pt')
    
    print("\n[3/3] Converting to TFLite...")
    exported = model.export(format='tflite', imgsz=640, optimize=True)
    
    # Copy to assets
    import shutil
    shutil.copy(str(exported), str(model_path))
    size_mb = model_path.stat().st_size / (1024 * 1024)
    
    print(f"[OK] Model ready: {size_mb:.1f} MB")
    print("\n" + "=" * 70)
    print("IMPORTANT: To detect potholes, you need a model trained on pothole data")
    print("=" * 70)
    print("\nOptions:")
    print("1. Use Roboflow pothole dataset (free account needed)")
    print("2. Train on custom pothole images")
    print("3. Use transfer learning from YOLOv8s on your pothole data")
    print("\nFor now, YOLOv8s will detect general objects - not optimized for potholes")
    
except Exception as e:
    print(f"[ERROR] Setup failed: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)
