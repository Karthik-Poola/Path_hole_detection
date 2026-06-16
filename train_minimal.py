#!/usr/bin/env python3
"""
Minimal YOLOv8 Pothole Training - 50 epochs, no validation duplication
"""

import sys
from pathlib import Path

print("="*60)
print("MINIMAL YOLOV8 TRAINING (No Disk Duplication)")
print("="*60)

try:
    from ultralytics import YOLO
    import os
    
    print("Step 1: Loading YOLOv8s model...")
    model = YOLO("yolov8s.pt")
    
    # Create minimal yaml with same data for train/val
    print("Step 2: Creating training config...")
    yaml_content = """
path: p:/pothole_app/synthetic_pothole_data
train: images/train
val: images/train

nc: 1
names: ['pothole']
"""
    
    yaml_path = "p:/pothole_app/synthetic_pothole_data/data_minimal.yaml"
    with open(yaml_path, "w") as f:
        f.write(yaml_content)
    
    print("Step 3: Starting training (50 epochs - minimal)...")
    print("Dataset: 450 training images, validation split from training")
    
    results = model.train(
        data=yaml_path,
        epochs=50,
        imgsz=640,
        batch=8,
        device="cpu",
        project="p:/pothole_app/yolo_runs",
        name="minimal_pothole_v3",
        exist_ok=True,
        verbose=False,
        save=True,
        patience=50
    )
    
    print("\n" + "="*60)
    print("TRAINING COMPLETE!")
    print("="*60)
    
    # Find and export best model
    best_model_path = "p:/pothole_app/yolo_runs/minimal_pothole_v3/weights/best.pt"
    if Path(best_model_path).exists():
        print(f"Best model found: {best_model_path}")
        
        print("\nStep 4: Exporting to TFLite...")
        model = YOLO(best_model_path)
        model.export(format="tflite", imgsz=640)
        
        # Find exported tflite file
        import glob
        tflite_files = glob.glob("p:/pothole_app/yolo_runs/minimal_pothole_v3/weights/*.tflite")
        
        if tflite_files:
            src = tflite_files[0]
            dst = "p:/pothole_app/assets/models/best.tflite"
            
            import shutil
            print(f"Copying {Path(src).name} -> best.tflite")
            shutil.copy(src, dst)
            
            size_mb = Path(dst).stat().st_size / (1024*1024)
            print(f"SUCCESS: Model deployed! ({size_mb:.1f} MB)")
        else:
            print("ERROR: TFLite export not found!")
    
except Exception as e:
    print(f"ERROR: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)

print("\nRestart backend server to use new model:")
print("  Get-Process node | Stop-Process")
print("  cd p:\\pothole_app\\backend")
print("  node server.js")
