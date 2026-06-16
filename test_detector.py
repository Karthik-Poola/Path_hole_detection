#!/usr/bin/env python3
import sys
sys.path.insert(0, 'p:/pothole_app/backend')
from simple_pothole_detector import SimplePotholeDetector
import cv2
import numpy as np

# Create better test image - road with multiple potholes
img = np.ones((480, 640, 3), dtype=np.uint8) * 120  # Gray road
cv2.circle(img, (200, 200), 30, (50, 50, 60), -1)   # Pothole 1
cv2.circle(img, (450, 250), 25, (55, 55, 65), -1)   # Pothole 2
cv2.circle(img, (320, 350), 35, (40, 40, 50), -1)   # Pothole 3
cv2.imwrite('p:/pothole_app/test_pothole.jpg', img)

# Test detector
detector = SimplePotholeDetector()
result = detector.detect('p:/pothole_app/test_pothole.jpg')
print(f"Test result: {result.get('count', 0)} pothole(s) detected")
if result.get('count', 0) > 0:
    print("SUCCESS: Detector is working!")
else:
    print("WARNING: No detections on test image")
