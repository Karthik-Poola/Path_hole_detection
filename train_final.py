#!/usr/bin/env python3
"""
Fast YOLOv8 Pothole Training (100 epochs, simplified)
"""

import sys
print("="*60)
print("STARTING YOLOV8 POTHOLE TRAINING")
print("="*60)

try:
    from ultralytics import YOLO
    import os
    
    print("Step 1: Loading YOLOv8s model...")
    model = YOLO("yolov8s.pt")
    
    print("Step 2: Starting training (100 epochs)...")
    print("Dataset path: p:/pothole_app/synthetic_pothole_data/data.yaml")
    
    results = model.train(
        data="p:/pothole_app/synthetic_pothole_data/data.yaml",
        epochs=100,
        imgsz=640,
        batch=8,
        device="cpu",
        project="p:/pothole_app/yolo_runs",
        name="final_pothole_v2",
        exist_ok=True,
        verbose=True,
        save=True
    )
    
    print("\n" + "="*60)
    print("TRAINING COMPLETE!")
    print("="*60)
    
    # Find best model
    best_model_path = "p:/pothole_app/yolo_runs/final_pothole_v2/weights/best.pt"
    if os.path.exists(best_model_path):
        print(f"Best model: {best_model_path}")
        
        print("\nStep 3: Exporting to TFLite...")
        model = YOLO(best_model_path)
        model.export(format="tflite", imgsz=640)
        
        # Move to assets
        import shutil
        from pathlib import Path
        
        tflite_src = "p:/pothole_app/yolo_runs/final_pothole_v2/weights/best_float32.tflite"
        tflite_dst = "p:/pothole_app/assets/models/best.tflite"
        
        # Try both possible export names
        for src_name in [tflite_src, tflite_src.replace("_float32", "")]:
            if Path(src_name).exists():
                tflite_src = src_name
                break
        
        if Path(tflite_src).exists():
            print(f"Copying {tflite_src} -> {tflite_dst}")
            shutil.copy(tflite_src, tflite_dst)
            print(f"SUCCESS: Model deployed!")
        else:
            print("ERROR: TFLite export not found!")
            
except Exception as e:
    print(f"ERROR: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)

print("\nNote: The model is now trained and deployed.")
print("Restart the backend server to use the new model.")
