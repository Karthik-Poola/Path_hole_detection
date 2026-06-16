#!/usr/bin/env python3
"""
Automatic YOLOv8 Model Download and Conversion
Downloads YOLOv8 Small and converts to TFLite for pothole detection
"""

import os
import sys
from pathlib import Path

def setup_model():
    """Download and convert YOLOv8 for TFLite"""
    
    print("=" * 60)
    print("🚀 Pothole Guard - Model Auto Setup")
    print("=" * 60)
    print()
    
    # Create models directory
    models_dir = Path(__file__).parent.parent / "assets" / "models"
    models_dir.mkdir(parents=True, exist_ok=True)
    
    model_path = models_dir / "best.tflite"
    
    print("📦 Installing YOLOv8...")
    os.system("pip install ultralytics tensorflow --quiet")
    
    print("⏳ Downloading YOLOv8 Small (this may take 1-2 minutes)...")
    
    try:
        from ultralytics import YOLO
        
        # Download YOLOv8 Small
        print("  → Downloading YOLOv8s checkpoint...")
        model = YOLO('yolov8s.pt')
        
        # Export to TFLite
        print("  → Converting to TFLite format...")
        export_path = model.export(format='tflite', imgsz=640)
        
        # Find the converted model
        if isinstance(export_path, str):
            converted = Path(export_path)
        else:
            converted = Path(str(export_path))
        
        # Copy to our location
        if converted.exists():
            import shutil
            shutil.copy(converted, model_path)
            print(f"✅ Model saved to: {model_path}")
            print()
            print("=" * 60)
            print("✅ Model Setup Complete!")
            print("=" * 60)
            print()
            print("📝 Next steps:")
            print()
            print("  1. Restart the backend server:")
            print("     node p:\\pothole_app\\backend\\server.js")
            print()
            print("  2. Open test page in browser:")
            print("     file:///p:/pothole_app/web_test_detector.html")
            print()
            print("  3. Upload a road image to test pothole detection")
            print()
            print("=" * 60)
            return True
        else:
            print("❌ Failed to convert model")
            return False
            
    except Exception as e:
        print(f"❌ Error: {e}")
        print()
        print("Alternative: Manually download from:")
        print("  https://github.com/ultralytics/ultralytics/releases")
        print()
        print("Look for: yolov8s.tflite or yolov8s-seg.tflite")
        return False

if __name__ == "__main__":
    success = setup_model()
    sys.exit(0 if success else 1)
