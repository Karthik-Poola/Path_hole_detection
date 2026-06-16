#!/usr/bin/env python3
"""
Download Kaggle Pothole Dataset and Train YOLOv8 for 100 Epochs
This will create a real pothole detector
"""

import os
import sys
from pathlib import Path
import subprocess
import shutil

print("=" * 80)
print("POTHOLE DETECTION MODEL TRAINING - Kaggle Dataset + YOLOv8 (100 Epochs)")
print("=" * 80)

# Step 1: Download dataset from Kaggle
dataset_url = "https://www.kaggle.com/datasets/andrewmvd/pothole-detection"
dataset_dir = Path("pothole_dataset")

print("\n[STEP 1] Downloading Kaggle Pothole Dataset...")
print(f"         Dataset: {dataset_url}")
print("         This may take a few minutes...\n")

# Try to download using kaggle CLI
try:
    # First check if kaggle CLI is installed
    subprocess.check_call(['kaggle', '--version'], 
                         stdout=subprocess.DEVNULL, 
                         stderr=subprocess.DEVNULL)
    
    print("[OK] Kaggle CLI found")
    print("     Downloading: andrewmvd/pothole-detection")
    
    # Download dataset
    os.system("kaggle datasets download -d andrewmvd/pothole-detection")
    
    # Extract
    print("     Extracting...")
    os.system("unzip -q andrewmvd-pothole-detection.zip -d pothole_dataset_raw")
    
    dataset_raw = Path("pothole_dataset_raw")
    if dataset_raw.exists():
        print("[OK] Dataset downloaded successfully")
    else:
        raise Exception("Download failed")
        
except Exception as e:
    print(f"[ERROR] Kaggle download failed: {e}")
    print("\n[FALLBACK] Manual download steps:")
    print("1. Visit: https://www.kaggle.com/datasets/andrewmvd/pothole-detection")
    print("2. Click 'Download' button")
    print("3. Extract to: pothole_dataset/")
    print("4. Run this script again")
    sys.exit(1)

# Step 2: Convert to YOLO format
print("\n[STEP 2] Converting dataset to YOLO format...")

dataset_dir.mkdir(exist_ok=True)
(dataset_dir / "images" / "train").mkdir(parents=True, exist_ok=True)
(dataset_dir / "images" / "val").mkdir(parents=True, exist_ok=True)
(dataset_dir / "labels" / "train").mkdir(parents=True, exist_ok=True)
(dataset_dir / "labels" / "val").mkdir(parents=True, exist_ok=True)

# Find and organize dataset files
raw_path = Path("pothole_dataset_raw")
if not raw_path.exists():
    raw_path = Path("Pothole_Image_Dataset")  # Alternative name

if raw_path.exists():
    print(f"[OK] Found dataset at: {raw_path}")
    
    # Copy images and labels
    import glob
    image_files = list(raw_path.glob("**/*.jpg")) + list(raw_path.glob("**/*.png"))
    xml_files = list(raw_path.glob("**/*.xml"))
    
    print(f"     Found {len(image_files)} images and {len(xml_files)} annotations")
    
    # Split into train/val (80/20)
    import random
    random.seed(42)
    shuffled = list(zip(image_files, xml_files))
    random.shuffle(shuffled)
    
    split_idx = int(len(shuffled) * 0.8)
    train_set = shuffled[:split_idx]
    val_set = shuffled[split_idx:]
    
    print(f"     Train: {len(train_set)}, Val: {len(val_set)}")
    
    # Function to convert XML to YOLO format
    def convert_xml_to_yolo(xml_file, img_width, img_height):
        """Convert pascal VOC XML to YOLO format"""
        try:
            import xml.etree.ElementTree as ET
            tree = ET.parse(xml_file)
            root = tree.getroot()
            
            yolo_labels = []
            
            for obj in root.findall('object'):
                bndbox = obj.find('bndbox')
                if bndbox is None:
                    continue
                    
                xmin = float(bndbox.find('xmin').text)
                ymin = float(bndbox.find('ymin').text)
                xmax = float(bndbox.find('xmax').text)
                ymax = float(bndbox.find('ymax').text)
                
                # Convert to YOLO format (normalized, center coords)
                x_center = ((xmin + xmax) / 2) / img_width
                y_center = ((ymin + ymax) / 2) / img_height
                width = (xmax - xmin) / img_width
                height = (ymax - ymin) / img_height
                
                # Class 0 = pothole
                yolo_labels.append(f"0 {x_center} {y_center} {width} {height}")
            
            return yolo_labels
        except Exception as e:
            print(f"[WARN] Could not parse {xml_file}: {e}")
            return []
    
    # Process train set
    print("     Processing train images...")
    for img_file, xml_file in train_set:
        try:
            # Copy image
            dest_img = dataset_dir / "images" / "train" / img_file.name
            shutil.copy(img_file, dest_img)
            
            # Convert and save label
            img = cv2.imread(str(img_file))
            if img is not None:
                h, w = img.shape[:2]
                labels = convert_xml_to_yolo(xml_file, w, h)
                
                if labels:
                    label_file = dataset_dir / "labels" / "train" / (img_file.stem + ".txt")
                    with open(label_file, 'w') as f:
                        f.write('\n'.join(labels))
        except Exception as e:
            print(f"     [SKIP] {img_file}: {e}")
    
    # Process val set
    print("     Processing val images...")
    for img_file, xml_file in val_set:
        try:
            dest_img = dataset_dir / "images" / "val" / img_file.name
            shutil.copy(img_file, dest_img)
            
            img = cv2.imread(str(img_file))
            if img is not None:
                h, w = img.shape[:2]
                labels = convert_xml_to_yolo(xml_file, w, h)
                
                if labels:
                    label_file = dataset_dir / "labels" / "val" / (img_file.stem + ".txt")
                    with open(label_file, 'w') as f:
                        f.write('\n'.join(labels))
        except Exception as e:
            print(f"     [SKIP] {img_file}: {e}")
    
    print("[OK] Dataset converted to YOLO format")
else:
    print(f"[ERROR] Could not find dataset at {raw_path}")
    sys.exit(1)

# Step 3: Create data.yaml
print("\n[STEP 3] Creating training configuration...")

import yaml

data_yaml = {
    'path': str(dataset_dir.absolute()),
    'train': 'images/train',
    'val': 'images/val',
    'nc': 1,
    'names': ['pothole']
}

yaml_file = dataset_dir / "data.yaml"
with open(yaml_file, 'w') as f:
    yaml.dump(data_yaml, f)

print(f"[OK] Configuration saved: {yaml_file}")

# Step 4: Train YOLOv8s with 100 epochs
print("\n[STEP 4] Training YOLOv8s for 100 epochs...")
print("         This will take 10-30 minutes depending on GPU availability")
print("         GPU: CUDA will be used if available")
print("         CPU: Will be slow but will work\n")

try:
    from ultralytics import YOLO
    
    # Load YOLOv8s pretrained model
    model = YOLO('yolov8s.pt')
    
    # Train for 100 epochs
    results = model.train(
        data=str(yaml_file),
        epochs=100,
        imgsz=640,
        batch=16,
        device=0,  # GPU 0, change to 'cpu' if no GPU
        patience=20,
        save=True,
        verbose=True,
        project='pothole_models',
        name='yolov8s_pothole'
    )
    
    print("\n[OK] Training complete!")
    print(f"     Results saved in: runs/detect/pothole_models/yolov8s_pothole/")
    print(f"     Best model: runs/detect/pothole_models/yolov8s_pothole/weights/best.pt")
    
    # Step 5: Convert to TFLite
    print("\n[STEP 5] Converting best model to TensorFlow Lite...")
    
    best_model = YOLO('runs/detect/pothole_models/yolov8s_pothole/weights/best.pt')
    exported = best_model.export(format='tflite', imgsz=640, optimize=True)
    
    print(f"[OK] Exported to TFLite: {exported}")
    
    # Copy to assets
    import shutil
    assets_dir = Path("assets") / "models"
    assets_dir.mkdir(parents=True, exist_ok=True)
    
    shutil.copy(str(exported), str(assets_dir / "best.tflite"))
    
    model_size = (assets_dir / "best.tflite").stat().st_size / (1024 * 1024)
    print(f"[OK] Model installed: {assets_dir / 'best.tflite'} ({model_size:.1f}MB)")
    
    print("\n" + "=" * 80)
    print("✅ POTHOLE DETECTION MODEL READY!")
    print("=" * 80)
    print("\nNext steps:")
    print("1. Restart backend server:")
    print("   cd backend && node server.js")
    print("\n2. Open test page and upload road images")
    print("   Your pothole detector is now trained and ready!")
    print("\nTraining results:")
    print(f"  - Epochs: 100")
    print(f"  - Model: YOLOv8s (fast & accurate)")
    print(f"  - Dataset: Pothole detection (Kaggle)")
    print(f"  - TFLite size: {model_size:.1f}MB")
    
except Exception as e:
    print(f"\n[ERROR] Training failed: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)
