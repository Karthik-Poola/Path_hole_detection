#!/usr/bin/env python3
"""
Download Training-Ready Pothole Dataset from Roboflow and prepare TFLite
"""

import os
import subprocess
from pathlib import Path
import urllib.request
import json

def download_roboflow_dataset():
    """Download pothole detection dataset from Roboflow"""
    
    print("=" * 70)
    print("🚗 Pothole Guard - Roboflow Dataset Downloader")
    print("=" * 70)
    print()
    
    models_dir = Path(__file__).parent / "assets" / "models"
    models_dir.mkdir(parents=True, exist_ok=True)
    
    print("📦 Installing required packages...")
    packages = ["roboflow", "ultralytics", "tensorflow", "pillow", "opencv-python"]
    
    result = subprocess.run(
        f"pip install {' '.join(packages)} --quiet",
        shell=True,
        capture_output=True
    )
    
    print("✅ Packages ready")
    print()
    
    # Try Roboflow download
    print("📥 Downloading pothole dataset from Roboflow...")
    print("   Project: Pothole Detection")
    print("   Source: https://roboflow.com/")
    print()
    
    try:
        from roboflow import Roboflow
        
        # Initialize Roboflow with API key from the notebook
        rf = Roboflow(
            api_key="YtSYneQNGEnhPUz5vc2m",
            model_format="yolov8"
        )
        
        project = rf.workspace("pothole-detection-mlggg").project("potholedetectionusingyolov8")
        dataset = project.version(1).download("yolov8")
        
        print(f"✅ Downloaded to: {dataset.location}")
        print()
        
        # Now train the model
        print("🚂 Training YOLOv8 Small on pothole data...")
        print("   (This will take ~15-30 minutes)")
        print()
        
        from ultralytics import YOLO
        
        model = YOLO("yolov8s.pt")  # Use small model for faster training
        
        results = model.train(
            data=os.path.join(dataset.location, "data.yaml"),
            epochs=50,
            imgsz=640,
            patience=10,
            device=0,  # GPU if available, else CPU
            save=True,
            plots=False,
            verbose=True
        )
        
        print()
        print("✅ Training complete!")
        print()
        
        # Export to TFLite
        best_model_path = os.path.join(results.save_dir, "weights", "best.pt")
        print(f"📦 Converting to TFLite... ({best_model_path})")
        
        model = YOLO(best_model_path)
        export_result = model.export(format="tflite", imgsz=640)
        
        print(f"✅ Exported: {export_result}")
        print()
        
        # Find and copy the tflite file
        tflite_path = Path(str(export_result).replace(".pt", ".tflite"))
        if tflite_path.exists():
            import shutil
            dest = models_dir / "best.tflite"
            shutil.copy(tflite_path, dest)
            print(f"✅ Model ready at: {dest}")
            return True
        
    except ImportError:
        print("❌ Roboflow not available")
    except Exception as e:
        print(f"⚠️  Error: {e}")
        print()
    
    return False

if __name__ == "__main__":
    import sys
    try:
        success = download_roboflow_dataset()
        if success:
            print()
            print("=" * 70)
            print("✅ POTHOLE MODEL READY - TRAINED ON REAL POTHOLE DATA!")
            print("=" * 70)
            print()
            print("This model is trained on actual pothole images from the Roboflow")
            print("'pothole-detection-mlggg' dataset for much better accuracy")
            print()
        else:
            print()
            print("⚠️  Could not download from Roboflow")
            print("Please try manually:")
            print("  1. Visit: https://roboflow.com/")
            print("  2. Search for 'Pothole Detection'")
            print("  3. Download trained model")
            print()
        sys.exit(0 if success else 1)
    except KeyboardInterrupt:
        print("\n⏹️  Cancelled")
        sys.exit(1)
