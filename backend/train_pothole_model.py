#!/usr/bin/env python3
"""
Train YOLOv8s on pothole detection using transfer learning
This fine-tunes a pre-trained model on pothole-specific data
"""

import os
import sys
from pathlib import Path
from ultralytics import YOLO
import yaml

print("=" * 70)
print("Pothole Detection Model Training (Transfer Learning)")
print("=" * 70)

# Create training dataset structure
data_dir = Path("pothole_dataset")
yaml_path = data_dir / "data.yaml"

# Check if we have training data
if not (data_dir / "images" / "train").exists():
    print("\n[ERROR] Training dataset not found at: pothole_dataset/images/train/")
    print("\nTo train the model, you need:")
    print("  1. Pothole images in: pothole_dataset/images/train/")
    print("  2. Labels in YOLO format in: pothole_dataset/labels/train/")
    print("\nQuick setup options:")
    print("  - Extract pothole dataset from Roboflow")
    print("  - Use your road image with manual annotations")
    print("  - Use public pothole dataset from GitHub")
    sys.exit(1)

print("\n[1/4] Loading pre-trained YOLOv8s...")
model = YOLO('yolov8s.pt')

print("[2/4] Starting training on pothole data...")
print("      Epochs: 50")
print("      Image size: 640")
print("      Using transfer learning (faster training)")

try:
    results = model.train(
        data=str(yaml_path),
        epochs=50,
        imgsz=640,
        device=0,  # GPU 0, or use 'cpu' if no GPU
        patience=10,
        verbose=True,
        pretrained=True,
    )
    
    print("[3/4] Converting best model to TFLite...")
    
    # Use best.pt from training results
    best_model = YOLO('runs/detect/train/weights/best.pt')
    exported = best_model.export(format='tflite', imgsz=640)
    
    # Copy to assets
    import shutil
    assets_dir = Path("assets") / "models"
    assets_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy(str(exported), str(assets_dir / "best.tflite"))
    
    print("[4/4] Model training complete!")
    print("\n✅ Pothole detection model ready!")
    print(f"   Model: {assets_dir / 'best.tflite'}")
    print("   Training metrics saved in runs/detect/train/")
    
except Exception as e:
    print(f"[ERROR] Training failed: {e}")
    print("\nTroubleshooting:")
    print("- Ensure dataset is in correct YOLO format")
    print("- Check CUDA/GPU availability")
    print("- Verify data.yaml file exists")
    sys.exit(1)
