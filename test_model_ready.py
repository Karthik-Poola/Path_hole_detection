#!/usr/bin/env python3
"""Test YOLOv8x model is ready"""
import sys
import json
sys.path.insert(0, "backend")

from tflite_inference import PotholeDetector

detector = PotholeDetector()

if detector.interpreter is None:
    print(json.dumps({"error": "Model not loaded"}))
    sys.exit(1)

print("[INFO] YOLOv8x (260.4MB) model ready!")
print(f"[OK] Inputs: {detector.interpreter.get_input_details()[0]['shape']}")
print(f"[OK] Outputs: {detector.interpreter.get_output_details()[0]['shape']}")
print("[SUCCESS] Ready to detect potholes!")
