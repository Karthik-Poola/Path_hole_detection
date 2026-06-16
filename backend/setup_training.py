#!/usr/bin/env python3
"""
Quick fine-tuning: Create synthetic training dataset and train YOLOv8s
This uses your road image to create training samples
"""

import os
import cv2
import numpy as np
from pathlib import Path
from ultralytics import YOLO
import yaml

# Note: This requires you to manually annotate potholes
# For quick demo, we'll create a dataset template

print("=" * 70)
print("Creating Pothole Training Dataset + Fine-tuning YOLOv8s")
print("=" * 70)

dataset_dir = Path("datasets/pothole")
dataset_dir.mkdir(parents=True, exist_ok=True)

# Create YAML file for training
data_yaml = {
    'path': str(Path.cwd() / "datasets/pothole"),
    'train': 'images/train',
    'val': 'images/val',
    'test': 'images/test',
    'nc': 1,  # Only pothole class
    'names': ['pothole']
}

# Create directories
for split in ['train', 'val', 'test']:
    (dataset_dir / 'images' / split).mkdir(parents=True, exist_ok=True)
    (dataset_dir / 'labels' / split).mkdir(parents=True, exist_ok=True)

# Save YAML
yaml_file = dataset_dir / 'data.yaml'
with open(yaml_file, 'w') as f:
    yaml.dump(data_yaml, f)

print(f"\n✅ Dataset structure created at: {dataset_dir}")
print("\nNext steps:")
print("\n1. COPY YOUR POTHOLE IMAGES HERE:")
print(f"   📁 {dataset_dir / 'images/train'}/")
print("\n2. CREATE LABELS in YOLO format (one .txt per image):")
print("   Example coords (normalized 0-1):")
print("   0 0.3 0.4 0.2 0.3")
print("   └─ [class_id] [x_center] [y_center] [width] [height]")
print("\n3. THEN RUN TRAINING:")
print("\n   python -c \"")
print("   from ultralytics import YOLO")
print("   model = YOLO('yolov8s.pt')")
print(f"   model.train(data='{yaml_file}', epochs=50, imgsz=640, device=0)\"")

print("\n" + "=" * 70)
print("ALTERNATIVE: Use Roboflow Pothole Dataset (Easiest)")
print("=" * 70)
print("""
1. Go to: https://roboflow.com/search?q=pothole
2. Find a pothole detection dataset
3. Export as YOLOv8 format
4. Extract to: datasets/pothole/
5. Run training command above
""")

print("\nFor now, YOLOv8s is ready but untrained on potholes.")
print("Need labeled pothole images to get real detection working!")
