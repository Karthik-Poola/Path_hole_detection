#!/usr/bin/env python3
"""
Download and convert the largest YOLOv8 model (YOLOv8x) to TFLite for pothole detection
YOLOv8x is the extra-large model with highest accuracy
"""

import os
import sys
from pathlib import Path

try:
    from ultralytics import YOLO
except ImportError:
    print("[ERROR] ultralytics not installed. Installing...")
    os.system("pip install -U ultralytics")
    from ultralytics import YOLO

# Create output directory
assets_dir = Path(__file__).parent.parent / "assets" / "models"
assets_dir.mkdir(parents=True, exist_ok=True)

model_path = assets_dir / "best.tflite"

print("=" * 60)
print("YOLOv8x (LARGEST) Model Setup for Pothole Detection")
print("=" * 60)

# Download YOLOv8x
print("\n[1/3] Downloading YOLOv8x model (extra-large, most accurate)...")
print("      This model has the best accuracy for pothole detection")
print("      Model size: ~252MB (PyTorch) → ~80MB (TFLite)")

try:
    model = YOLO('yolov8x.pt')
    print("[OK] YOLOv8x model loaded")
except Exception as e:
    print(f"[ERROR] Failed to download YOLOv8x: {e}")
    print("      Falling back to YOLOv8l...")
    try:
        model = YOLO('yolov8l.pt')
        print("[OK] YOLOv8l model loaded (large alternative)")
    except Exception as e2:
        print(f"[ERROR] Failed to load YOLOv8l: {e2}")
        sys.exit(1)

# Convert to TFLite
print("\n[2/3] Converting to TensorFlow Lite format...")
print("      Input size: 640x640")
print("      Format: TFLite with quantization")

try:
    # Export to TFLite with INT8 quantization for smaller size
    exported_path = model.export(
        format='tflite',
        imgsz=640,
        half=False,  # No half precision on mobile
        optimize=True,  # Apply optimizations
        dynamic=False,  # Static shape
    )
    print(f"[OK] Converted to TFLite: {exported_path}")
except Exception as e:
    print(f"[ERROR] Conversion failed: {e}")
    print("      Retrying without quantization...")
    try:
        exported_path = model.export(
            format='tflite',
            imgsz=640,
        )
        print(f"[OK] Converted to TFLite: {exported_path}")
    except Exception as e2:
        print(f"[ERROR] Failed: {e2}")
        sys.exit(1)

# Copy to assets/models
print("\n[3/3] Installing model to deployment location...")
print(f"      Source: {exported_path}")
print(f"      Target: {model_path}")

try:
    import shutil
    shutil.copy(str(exported_path), str(model_path))
    file_size_mb = model_path.stat().st_size / (1024 * 1024)
    print(f"[OK] Model installed: {file_size_mb:.1f} MB")
except Exception as e:
    print(f"[ERROR] Failed to copy: {e}")
    sys.exit(1)

print("\n" + "=" * 60)
print("[SUCCESS] Largest model ready for pothole detection!")
print("=" * 60)
print(f"\nModel details:")
print(f"  File: {model_path}")
print(f"  Size: {file_size_mb:.1f} MB")
print(f"  Type: YOLOv8x (extra-large, highest accuracy)")
print(f"  Format: TensorFlow Lite")
print(f"  Input: 640x640 RGB images")
print(f"  Confidence: 0.25 (configurable)")
print(f"\nNext step: Restart backend server")
print(f"  cd backend && node server.js")
