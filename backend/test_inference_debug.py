#!/usr/bin/env python3
"""Debug script to test TFLite inference with detailed output"""

import sys
import json
import cv2
import numpy as np
from pathlib import Path

try:
    import tensorflow as tf
    from tensorflow import lite
    print("[OK] TensorFlow imported", file=sys.stderr)
except ImportError as e:
    print(f"[ERROR] TensorFlow import failed: {e}", file=sys.stderr)
    sys.exit(1)

# Model path
model_path = Path(__file__).parent.parent / "assets" / "models" / "best.tflite"
print(f"[INFO] Model path: {model_path}", file=sys.stderr)
print(f"[INFO] Model exists: {model_path.exists()}", file=sys.stderr)

if not model_path.exists():
    print(f"[ERROR] Model not found at {model_path}", file=sys.stderr)
    sys.exit(1)

# Load model
try:
    interpreter = lite.Interpreter(model_path=str(model_path))
    interpreter.allocate_tensors()
    print("[OK] Model loaded and tensors allocated", file=sys.stderr)
except Exception as e:
    print(f"[ERROR] Failed to load model: {e}", file=sys.stderr)
    sys.exit(1)

# Get input/output details
input_details = interpreter.get_input_details()
output_details = interpreter.get_output_details()

print(f"[INFO] Input shape: {input_details[0]['shape']}", file=sys.stderr)
print(f"[INFO] Input dtype: {input_details[0]['dtype']}", file=sys.stderr)
print(f"[INFO] Output shape: {output_details[0]['shape']}", file=sys.stderr)
print(f"[INFO] Output dtype: {output_details[0]['dtype']}", file=sys.stderr)

# Test with a sample image
if len(sys.argv) > 1:
    image_path = sys.argv[1]
    print(f"[INFO] Loading image: {image_path}", file=sys.stderr)
    
    try:
        image = cv2.imread(image_path)
        if image is None:
            print(f"[ERROR] Could not load image: {image_path}", file=sys.stderr)
            sys.exit(1)
        
        print(f"[INFO] Image shape: {image.shape}", file=sys.stderr)
        
        # Resize to model input size
        input_shape = input_details[0]['shape']
        input_size = input_shape[1]  # Assuming square input
        
        image_resized = cv2.resize(image, (input_size, input_size))
        print(f"[INFO] Resized shape: {image_resized.shape}", file=sys.stderr)
        
        # Normalize
        image_tensor = image_resized.astype(np.float32) / 255.0
        image_tensor = np.expand_dims(image_tensor, 0)
        print(f"[INFO] Tensor shape: {image_tensor.shape}", file=sys.stderr)
        
        # Run inference
        interpreter.set_tensor(input_details[0]['index'], image_tensor)
        interpreter.invoke()
        
        # Get output
        output = interpreter.get_tensor(output_details[0]['index'])
        print(f"[INFO] Output shape: {output.shape}", file=sys.stderr)
        print(f"[INFO] Output dtype: {output.dtype}", file=sys.stderr)
        print(f"[INFO] Output min/max: {output.min():.4f}/{output.max():.4f}", file=sys.stderr)
        
        # Check if output looks like YOLO format
        if output.shape[-1] >= 80:
            print(f"[INFO] Output appears to be YOLO format (last dim={output.shape[-1]})", file=sys.stderr)
        
        print("[OK] Inference successful!", file=sys.stderr)
        
        # Output JSON
        print(json.dumps({
            "success": True,
            "model_info": {
                "input_shape": str(input_details[0]['shape']),
                "output_shape": str(output_details[0]['shape']),
                "output_sample": output.flatten()[:10].tolist()
            }
        }))
        
    except Exception as e:
        print(f"[ERROR] Inference failed: {e}", file=sys.stderr)
        import traceback
        traceback.print_exc(file=sys.stderr)
        print(json.dumps({"error": str(e)}))
else:
    print("[INFO] No image provided. Model structure OK.", file=sys.stderr)
    print(json.dumps({
        "success": True,
        "model_ready": True,
        "input_shape": str(input_details[0]['shape']),
        "output_shape": str(output_details[0]['shape'])
    }))
