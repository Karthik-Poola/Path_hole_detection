#!/usr/bin/env python3
"""
Train YOLOv8 on Pothole Dataset for 100 Epochs
Converts Kaggle dataset format to YOLO and trains
"""

import os
import sys
import shutil
import random
import xml.etree.ElementTree as ET
import cv2
from pathlib import Path
from tqdm import tqdm

print("=" * 80)
print("POTHOLE DATASET → YOLO FORMAT → TRAINING (100 EPOCHS)")
print("=" * 80)

# Find dataset
dataset_raw = Path("pothole_dataset_raw")
if not dataset_raw.exists():
    # Try alternative names
    for alt_name in ["Pothole_Image_Dataset", "pothole-detection", "pothole"]:
        alt_path = Path(alt_name)
        if alt_path.exists():
            dataset_raw = alt_path
            break

if not dataset_raw.exists():
    print("[ERROR] Dataset not found!")
    print("        Expected: pothole_dataset_raw/")
    print("        Run: python step1_download_kaggle.py")
    sys.exit(1)

print(f"\n[STEP 1] Found dataset at: {dataset_raw}")

# Prepare YOLO dataset structure
yolo_dataset = Path("pothole_dataset_yolo")
(yolo_dataset / "images" / "train").mkdir(parents=True, exist_ok=True)
(yolo_dataset / "images" / "val").mkdir(parents=True, exist_ok=True)
(yolo_dataset / "labels" / "train").mkdir(parents=True, exist_ok=True)
(yolo_dataset / "labels" / "val").mkdir(parents=True, exist_ok=True)

print(f"[STEP 2] Converting to YOLO format at: {yolo_dataset}")

# Find all images and annotations
image_files = []
for ext in ['*.jpg', '*.jpeg', '*.png', '*.JPG', '*.PNG']:
    image_files.extend(dataset_raw.glob(f"**/{ext}"))

print(f"         Found {len(image_files)} images")

if len(image_files) == 0:
    print("[ERROR] No images found in dataset!")
    sys.exit(1)

# Find XML annotations
xml_files = list(dataset_raw.glob("**/*.xml"))
print(f"         Found {len(xml_files)} annotations")

# Create mapping
image_dict = {img.stem: img for img in image_files}
xml_dict = {xml.stem: xml for xml in xml_files}

# Process each image
converted_count = 0
train_count = 0
val_count = 0

print(f"\n[STEP 3] Converting {len(image_dict)} images to YOLO format...")

# Random split 80/20
random.seed(42)
all_stems = list(image_dict.keys())
random.shuffle(all_stems)
split = int(len(all_stems) * 0.8)
train_stems = all_stems[:split]
val_stems = all_stems[split:]

def convert_xml_to_yolo(xml_path, img_height, img_width):
    """Convert Pascal VOC XML to YOLO format"""
    try:
        tree = ET.parse(xml_path)
        root = tree.getroot()
        
        labels = []
        for obj in root.findall('object'):
            bndbox = obj.find('bndbox')
            if bndbox is None:
                continue
            
            xmin = float(bndbox.find('xmin').text)
            ymin = float(bndbox.find('ymin').text)
            xmax = float(bndbox.find('xmax').text)
            ymax = float(bndbox.find('ymax').text)
            
            # Normalize to 0-1
            x_center = (xmin + xmax) / 2 / img_width
            y_center = (ymin + ymax) / 2 / img_height
            width = (xmax - xmin) / img_width
            height = (ymax - ymin) / img_height
            
            # Class 0 = pothole
            labels.append(f"0 {x_center:.6f} {y_center:.6f} {width:.6f} {height:.6f}")
        
        return labels
    except Exception as e:
        return []

# Process training set
print("         Processing TRAIN set...")
for stem in tqdm(train_stems, desc="Train"):
    img_file = image_dict.get(stem)
    xml_file = xml_dict.get(stem)
    
    if img_file and img_file.exists():
        try:
            # Read image
            img = cv2.imread(str(img_file))
            if img is None:
                continue
            
            h, w = img.shape[:2]
            
            # Copy image
            dst_img = yolo_dataset / "images" / "train" / img_file.name
            shutil.copy(img_file, dst_img)
            
            # Convert and save label
            if xml_file and xml_file.exists():
                labels = convert_xml_to_yolo(xml_file, h, w)
                if labels:
                    label_file = yolo_dataset / "labels" / "train" / f"{img_file.stem}.txt"
                    with open(label_file, 'w') as f:
                        f.write('\n'.join(labels))
                    train_count += 1
        except Exception as e:
            pass

# Process validation set
print("         Processing VAL set...")
for stem in tqdm(val_stems, desc="Val"):
    img_file = image_dict.get(stem)
    xml_file = xml_dict.get(stem)
    
    if img_file and img_file.exists():
        try:
            img = cv2.imread(str(img_file))
            if img is None:
                continue
            
            h, w = img.shape[:2]
            
            dst_img = yolo_dataset / "images" / "val" / img_file.name
            shutil.copy(img_file, dst_img)
            
            if xml_file and xml_file.exists():
                labels = convert_xml_to_yolo(xml_file, h, w)
                if labels:
                    label_file = yolo_dataset / "labels" / "val" / f"{img_file.stem}.txt"
                    with open(label_file, 'w') as f:
                        f.write('\n'.join(labels))
                    val_count += 1
        except Exception as e:
            pass

print(f"[OK] Converted {train_count} train + {val_count} val images")

# Create data.yaml
print("\n[STEP 4] Creating training configuration...")

yaml_content = f"""path: {yolo_dataset.absolute()}
train: images/train
val: images/val
nc: 1
names: ['pothole']
"""

yaml_file = yolo_dataset / "data.yaml"
with open(yaml_file, 'w') as f:
    f.write(yaml_content)

print(f"[OK] Config: {yaml_file}")

# Train YOLOv8s
print("\n[STEP 5] Training YOLOv8s for 100 EPOCHS...")
print("         Batch: 16 | Image Size: 640 | Device: GPU (or CPU)")
print("         This will take 10-60 minutes depending on hardware\n")

try:
    from ultralytics import YOLO
    
    # Load pretrained YOLOv8s
    model = YOLO('yolov8s.pt')
    
    # Train
    results = model.train(
        data=str(yaml_file),
        epochs=100,  # ← YOU REQUESTED 100 EPOCHS
        imgsz=640,
        batch=16,
        device=0,  # GPU, use 'cpu' if no GPU
        patience=20,
        save=True,
        verbose=True,
        project='runs/detect',
        name='pothole_yolov8s_100epochs'
    )
    
    print("\n[OK] Training complete!")
    
    # Convert best model to TFLite
    print("\n[STEP 6] Converting to TensorFlow Lite...")
    
    best_pt = Path("runs/detect/pothole_yolov8s_100epochs/weights/best.pt")
    if best_pt.exists():
        best_model = YOLO(str(best_pt))
        exported = best_model.export(format='tflite', imgsz=640, optimize=True)
        
        print(f"[OK] TFLite exported: {exported}")
        
        # Copy to assets
        assets_dir = Path("assets") / "models"
        assets_dir.mkdir(parents=True, exist_ok=True)
        
        tflite_dest = assets_dir / "best.tflite"
        shutil.copy(str(exported), str(tflite_dest))
        
        size_mb = tflite_dest.stat().st_size / (1024 * 1024)
        
        print(f"[OK] Installed: {tflite_dest} ({size_mb:.1f}MB)")
        
        print("\n" + "=" * 80)
        print("✅ POTHOLE DETECTION MODEL FULLY TRAINED!")
        print("=" * 80)
        print(f"""
Model Details:
  - Framework: YOLOv8s
  - Training Data: {train_count} images
  - Validation Data: {val_count} images
  - Epochs: 100
  - Image Size: 640x640
  - Format: TensorFlow Lite
  - Model File: {tflite_dest}
  
Next: Restart backend and test!
  $ cd backend && node server.js
""")
    else:
        print("[ERROR] best.pt not found after training!")
        
except Exception as e:
    print(f"[ERROR] Training failed: {e}")
    import traceback
    traceback.print_exc()
    sys.exit(1)
