#!/usr/bin/env python3
"""Test complete inference pipeline with a sample image"""

import sys
import json
import cv2
import numpy as np
from pathlib import Path

# Add backend to path
sys.path.insert(0, str(Path(__file__).parent))

from tflite_inference import PotholeDetector

# Create a test image (a simple image with some features)
print("[INFO] Creating test image...", file=sys.stderr)

# Create a 640x480 image with some shapes that might trigger detection
test_image = np.ones((480, 640, 3), dtype=np.uint8) * 255

# Draw some dark circles to simulate potential potholes
cv2.circle(test_image, (150, 200), 30, (50, 50, 50), -1)
cv2.circle(test_image, (400, 250), 25, (60, 60, 60), -1)
cv2.circle(test_image, (300, 100), 35, (40, 40, 40), -1)

# Add some noise and variation
for i in range(50):
    x = np.random.randint(0, 640)
    y = np.random.randint(0, 480)
    cv2.circle(test_image, (x, y), np.random.randint(2, 8), (80, 80, 80), -1)

# Save test image
test_path = Path(__file__).parent / "test_image.jpg"
cv2.imwrite(str(test_path), test_image)
print(f"[INFO] Test image saved to {test_path}", file=sys.stderr)

# Test detection
print("[INFO] Loading detector...", file=sys.stderr)
detector = PotholeDetector()

if detector.interpreter is None:
    print("[ERROR] Detector failed to initialize", file=sys.stderr)
    sys.exit(1)

print("[INFO] Running detection...", file=sys.stderr)
result = detector.detect(str(test_path))

print("[INFO] Detection complete", file=sys.stderr)
print("[INFO] Result:", file=sys.stderr)
print(json.dumps(result, indent=2), file=sys.stderr)

# Output JSON for verification
print(json.dumps(result))
