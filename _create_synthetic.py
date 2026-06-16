
import cv2
import numpy as np
from pathlib import Path
import random
import os

# Create directories
data_dir = Path("p:/pothole_app/synthetic_pothole_data")
(data_dir / "images" / "train").mkdir(parents=True, exist_ok=True)
(data_dir / "images" / "val").mkdir(parents=True, exist_ok=True)
(data_dir / "labels" / "train").mkdir(parents=True, exist_ok=True)
(data_dir / "labels" / "val").mkdir(parents=True, exist_ok=True)

# Generate 500 synthetic pothole images
num_train = 450
num_val = 50

for idx in range(num_train + num_val):
    is_val = idx >= num_train
    subset = "val" if is_val else "train"
    
    # Create random road/asphalt image
    img = np.ones((640, 640, 3), dtype=np.uint8) * np.random.randint(80, 140)
    
    # Add texture/noise
    noise = np.random.randint(-20, 20, (640, 640, 3), dtype=np.int16)
    img = np.clip(img.astype(np.int16) + noise, 0, 255).astype(np.uint8)
    
    # Generate random pothole locations (1-5 potholes per image)
    num_potholes = random.randint(1, 5)
    labels = []
    
    for _ in range(num_potholes):
        # Random pothole center
        cx = random.randint(100, 540)
        cy = random.randint(100, 540)
        
        # Random size
        w = random.randint(40, 150)
        h = random.randint(40, 150)
        
        # Draw dark circular pothole
        cv2.ellipse(img, (cx, cy), (w//2, h//2), 0, 0, 360, (30, 30, 40), -1)
        
        # Add inner shadow for depth
        cv2.ellipse(img, (cx-5, cy-5), (w//3, h//3), 0, 0, 360, (50, 50, 60), -1)
        
        # Add cracks/texture
        for _ in range(random.randint(2, 5)):
            x1 = cx + random.randint(-w//2, w//2)
            y1 = cy + random.randint(-h//2, h//2)
            x2 = cx + random.randint(-w//2, w//2)
            y2 = cy + random.randint(-h//2, h//2)
            cv2.line(img, (x1, y1), (x2, y2), (40, 40, 50), 1)
        
        # Normalized YOLO format: class cx cy w h (all 0-1)
        cx_norm = cx / 640
        cy_norm = cy / 640
        w_norm = w / 640
        h_norm = h / 640
        
        labels.append(f"0 {cx_norm:.4f} {cy_norm:.4f} {w_norm:.4f} {h_norm:.4f}")
    
    # Save image
    img_path = data_dir / "images" / subset / f"pothole_{idx:04d}.jpg"
    cv2.imwrite(str(img_path), img)
    
    # Save labels
    label_path = data_dir / "labels" / subset / f"pothole_{idx:04d}.txt"
    with open(label_path, "w") as f:
        f.write("\n".join(labels))
    
    if (idx + 1) % 50 == 0:
        print(f"Generated {idx + 1}/{num_train + num_val} images")

print(f"Dataset created: {num_train} training, {num_val} validation images")
