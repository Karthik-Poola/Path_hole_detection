#!/usr/bin/env python3
"""
Pothole Model Setup - Get the Best Pothole Detection Model
Provides 3 options for the best pothole detection
"""

import os
import sys
from pathlib import Path

def show_menu():
    print("=" * 70)
    print("🚗 Pothole Guard - Best Model Setup")
    print("=" * 70)
    print()
    print("Which pothole model would you like to use?")
    print()
    print("1️⃣  AUTO - Download & train on Roboflow pothole dataset")
    print("   Time: ~30-60 min | Accuracy: BEST ⭐⭐⭐⭐⭐")
    print()
    print("2️⃣  QUICK - Download pre-trained YOLOv8 Small")
    print("   Time: 2 min | Accuracy: Good ⭐⭐⭐⭐")
    print()
    print("3️⃣  MANUAL - Use your own trained model")
    print("   Time: 0 min | Accuracy: Your choice")
    print()
    print("=" * 70)
    print()
    
    choice = input("Enter choice (1-3): ").strip()
    return choice

def setup_auto_training():
    """Option 1: Auto download and train"""
    print()
    print("Starting automatic pothole model training...")
    print("This will:")
    print("  1. Download pothole dataset from Roboflow (~100MB)")
    print("  2. Train YOLOv8 on pothole data (~30-60 min)")
    print("  3. Convert to TFLite")
    print()
    
    try:
        print("Installing packages...")
        os.system("pip install roboflow ultralytics tensorflow opencv-python pillow --quiet")
        
        print("Downloading Roboflow dataset...")
        from roboflow import Roboflow
        
        rf = Roboflow(api_key="YtSYneQNGEnhPUz5vc2m")
        project = rf.workspace("pothole-detection-mlggg").project("potholedetectionusingyolov8")
        dataset = project.version(1).download("yolov8")
        
        print(f"✅ Dataset ready at: {dataset.location}")
        print()
        print("Starting training (this will take a while)...")
        print()
        
        from ultralytics import YOLO
        
        model = YOLO("yolov8s.pt")
        results = model.train(
            data=os.path.join(dataset.location, "data.yaml"),
            epochs=50,
            imgsz=640,
            device="cpu",
            patience=10
        )
        
        # Export to TFLite
        best_pt = os.path.join(results.save_dir, "weights", "best.pt")
        model = YOLO(best_pt)
        export_path = model.export(format="tflite", imgsz=640)
        
        models_dir = Path(__file__).parent / "assets" / "models"
        models_dir.mkdir(parents=True, exist_ok=True)
        
        import shutil
        shutil.copy(export_path, models_dir / "best.tflite")
        
        print()
        print("=" * 70)
        print("✅ POTHOLE MODEL TRAINED & READY!")
        print("=" * 70)
        return True
        
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def setup_quick_model():
    """Option 2: Quick setup with generic YOLOv8"""
    print()
    print("Setting up generic YOLOv8 Small model...")
    print("(This is already downloaded from earlier)")
    print()
    
    models_dir = Path(__file__).parent / "assets" / "models"
    tflite_path = models_dir / "best.tflite"
    
    if tflite_path.exists():
        print(f"✅ Model already ready at: {tflite_path}")
        return True
    
    print("Downloading and converting YOLOv8 Small...")
    
    try:
        from ultralytics import YOLO
        
        model = YOLO("yolov8s.pt")
        export_path = model.export(format="tflite", imgsz=640)
        
        models_dir.mkdir(parents=True, exist_ok=True)
        import shutil
        shutil.copy(export_path, tflite_path)
        
        print(f"✅ Model ready: {tflite_path}")
        return True
    except Exception as e:
        print(f"❌ Error: {e}")
        return False

def setup_manual_model():
    """Option 3: Manual model setup"""
    print()
    print("Manual Model Setup Instructions:")
    print()
    print("Option A - Use GitHub pothole model:")
    print("  1. Visit: https://github.com/Mallesh-S/Pathole-detection-using-yolo-")
    print("  2. Download their trained 'best.pt' file")
    print("  3. Convert to TFLite using:")
    print()
    print("     from ultralytics import YOLO")
    print("     model = YOLO('best.pt')")
    print("     model.export(format='tflite', imgsz=640)")
    print()
    print("  4. Place in: assets/models/best.tflite")
    print()
    print("Option B - Use your own trained model:")
    print("  1. Prepare your .pt or .onnx model")
    print("  2. Convert to TFLite as shown above")
    print("  3. Place in: assets/models/best.tflite")
    print()
    return True

def main():
    choice = show_menu()
    
    if choice == "1":
        success = setup_auto_training()
    elif choice == "2":
        success = setup_quick_model()
    elif choice == "3":
        setup_manual_model()
        success = True
    else:
        print("❌ Invalid choice")
        return False
    
    if success:
        print()
        print("=" * 70)
        print("📝 NEXT STEPS:")
        print("=" * 70)
        print()
        print("1. Start backend:")
        print("   node p:\\pothole_app\\backend\\server.js")
        print()
        print("2. Open test page:")
        print("   file:///p:/pothole_app/web_test_detector.html")
        print()
        print("3. Upload road images to test pothole detection!")
        print()
        print("=" * 70)
        return True
    
    return False

if __name__ == "__main__":
    try:
        success = main()
        sys.exit(0 if success else 1)
    except KeyboardInterrupt:
        print("\n⏹️  Cancelled")
        sys.exit(1)
