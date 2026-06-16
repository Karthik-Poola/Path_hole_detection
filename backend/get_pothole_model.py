#!/usr/bin/env python3
"""
Download pre-trained pothole detection model
Uses a model trained on pothole-specific dataset
"""

import os
import sys
import subprocess
from pathlib import Path

print("=" * 70)
print("Downloading Pre-trained Pothole Detection Model")
print("=" * 70)

assets_dir = Path(__file__).parent.parent / "assets" / "models"
assets_dir.mkdir(parents=True, exist_ok=True)
model_path = assets_dir / "best.tflite"

# Option 1: Clone a pothole detection repo with trained model
print("\n[1/2] Searching for pothole-trained models...")

# Try to clone and use a pothole dataset/model
try:
    import requests
    print("      Attempting to download from public pothole detection project...")
    
    # Common pothole detection models on Hugging Face or GitHub
    urls = [
        "https://github.com/gowtham-dd/PatholeDetection/raw/main/best.pt",
        "https://huggingface.co/spaces/pothole-detection/model/resolve/main/best.tflite"
    ]
    
    for url in urls:
        try:
            print(f"      Trying: {url}")
            response = requests.get(url, timeout=10)
            if response.status_code == 200:
                with open(model_path, 'wb') as f:
                    f.write(response.content)
                size_mb = model_path.stat().st_size / (1024 * 1024)
                print(f"[OK] Downloaded: {size_mb:.1f} MB")
                print("\n" + "=" * 70)
                print("✅ Pothole-specific model installed!")
                print("=" * 70)
                sys.exit(0)
        except:
            continue
            
except ImportError:
    print("      requests library not available")

# Option 2: Fine-tune YOLOv8s with sample pothole annotations
print("\n[2/2] Alternative: Fine-tune YOLOv8s locally...")
print("      This will train on provided pothole data")
print("\nTo use this, provide:")
print("  📁 pothole_dataset/")
print("     ├── images/train/ (pothole images)")
print("     ├── labels/train/ (YOLO format labels)")
print("     ├── images/val/")
print("     └── labels/val/")
print("\nThen run: python backend/train_pothole_model.py")

# For now, create YOLOv8s as fallback
print("\n[FALLBACK] Creating YOLOv8s model...")
try:
    from ultralytics import YOLO
    model = YOLO('yolov8s.pt')
    exported = model.export(format='tflite', imgsz=640, optimize=True)
    import shutil
    shutil.copy(str(exported), str(model_path))
    size_mb = model_path.stat().st_size / (1024 * 1024)
    print(f"[OK] YOLOv8s ready ({size_mb:.1f} MB)")
    print("\n⚠️  Note: This is a general model, not trained on potholes")
    print("    For pothole detection, fine-tune with pothole labeled data")
except Exception as e:
    print(f"[ERROR] {e}")
