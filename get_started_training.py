#!/usr/bin/env python3
"""
Quick Setup: Download Roboflow Pothole Dataset and Train
This gets you a real pothole detector in minutes
"""

import subprocess
import sys
from pathlib import Path

print("=" * 70)
print("Option 1: Roboflow Pothole Dataset Training (EASIEST)")
print("=" * 70)

steps = """
STEP 1: Get Free Roboflow Dataset
  └─ Visit: https://roboflow.com/search?q=pothole
  └─ Click any pothole detection dataset (free ones available)
  └─ Sign up free account if needed
  
STEP 2: Export Dataset
  └─ Click "Export"
  └─ Select Format: "YOLOv8"
  └─ Click "Download ZIP"
  └─ Extract to: datasets/pothole/
  
STEP 3: Train Model (5-10 minutes)
  └─ Run: python -c "
from ultralytics import YOLO
model = YOLO('yolov8s.pt')
results = model.train(
  data='datasets/pothole/data.yaml',
  epochs=50,
  imgsz=640,
  device=0  # GPU (or 'cpu' if no GPU)
)
"
  
STEP 4: Restart Backend
  └─ Your new model will be at: assets/models/best.tflite
  └─ Restart: python manage.py runserver
  
Result: Real pothole detection working! ✅
"""

print(steps)

print("\n" + "=" * 70)
print("Option 2: Manual Training (For Your Own Images)")
print("=" * 70)

print("""
If you have pothole images:
1. Put images in: datasets/pothole/images/
2. Annotate with: labelImg or Roboflow Annotate
3. Save labels in YOLOv8 format
4. Run same training command

(Recommendation: Use Roboflow's free annotation tool)
""")

print("\n" + "=" * 70)
print("Option 3: Use Pre-trained Weights")
print("=" * 70)

print("""
If a pothole model exists on HuggingFace:
1. Download best.pt weights
2. Convert to TFLite
3. Copy to assets/models/
4. Restart backend

(Currently searching for public pothole models...)
""")
