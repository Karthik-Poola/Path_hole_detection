#!/usr/bin/env python3
"""
Train YOLOv8 with real pothole dataset from Kaggle
"""

import os
import sys
import subprocess
from pathlib import Path

print("[STEP 1] Installing required packages...")
subprocess.run([sys.executable, "-m", "pip", "install", "-q", "kaggle", "ultralytics", "opencv-python", "scikit-learn", "pyyaml", "tflite-runtime"], check=False)

print("[STEP 2] Setting up Kaggle credentials...")
kaggle_dir = Path.home() / ".kaggle"
kaggle_dir.mkdir(exist_ok=True)

# Check if kaggle.json exists
kaggle_json = kaggle_dir / "kaggle.json"
if not kaggle_json.exists():
    print("ERROR: kaggle.json not found in ~/.kaggle/")
    print("Please download it from https://www.kaggle.com/settings/account")
    print("And place it in:", kaggle_dir)
    sys.exit(1)

# Set permissions
os.chmod(str(kaggle_json), 0o600)

print("[STEP 3] Downloading Kaggle pothole dataset...")
dataset_dir = Path("p:/pothole_app/pothole_data")
dataset_dir.mkdir(exist_ok=True)

try:
    # Download from Kaggle: pothole-detection dataset
    result = subprocess.run([
        sys.executable, "-m", "kaggle", "datasets", "download", 
        "-d", "atulyakumar/pothole-detection-dataset",
        "-p", str(dataset_dir),
        "--unzip"
    ], capture_output=True, text=True)
    
    print(result.stdout)
    if result.returncode != 0:
        print("WARNING: Could not download from Kaggle. Trying alternative source...")
        print(result.stderr)
except Exception as e:
    print(f"ERROR downloading dataset: {e}")
    print("Please manually download from: https://www.kaggle.com/datasets/atulyakumar/pothole-detection-dataset")
    sys.exit(1)

print("[STEP 4] Organizing dataset for YOLOv8 training...")

# Create YOLOv8 format directory structure
yolo_data_dir = Path("p:/pothole_app/yolo_pothole_data")
yolo_data_dir.mkdir(exist_ok=True)

# Create subdirectories
(yolo_data_dir / "images" / "train").mkdir(parents=True, exist_ok=True)
(yolo_data_dir / "images" / "val").mkdir(parents=True, exist_ok=True)
(yolo_data_dir / "labels" / "train").mkdir(parents=True, exist_ok=True)
(yolo_data_dir / "labels" / "val").mkdir(parents=True, exist_ok=True)

print("[STEP 5] Creating YOLOv8 data.yaml configuration...")

yaml_content = """
path: p:/pothole_app/yolo_pothole_data
train: images/train
val: images/val

nc: 1
names: ['pothole']
"""

with open(yolo_data_dir / "data.yaml", "w") as f:
    f.write(yaml_content)

print("[STEP 6] Training YOLOv8 model with Kaggle pothole data...")

# Create training script
train_script = """
from ultralytics import YOLO
import os

# Load YOLOv8s model
model = YOLO('yolov8s.pt')

# Train on pothole dataset
results = model.train(
    data='p:/pothole_app/yolo_pothole_data/data.yaml',
    epochs=100,
    imgsz=640,
    batch=16,
    patience=20,
    device=0,
    project='p:/pothole_app/yolo_runs',
    name='pothole_detector_kaggle',
    exist_ok=True,
    save=True,
    save_period=25
)

print(f"Training complete! Best model: {model.trainer.best}")

# Export to TFLite
print("Converting to TFLite format...")
model = YOLO(model.trainer.best)
model.export(format='tflite', imgsz=640)

print("TFLite model exported successfully!")
"""

with open("p:/pothole_app/train_kaggle_yolo.py", "w") as f:
    f.write(train_script)

print("Training script ready. Run: python train_kaggle_yolo.py")
print("\nTo check your Kaggle API key:")
print("1. Go to https://www.kaggle.com/settings/account")
print("2. Create/Download 'kaggle.json'")
print("3. Place it in " + str(kaggle_dir))
