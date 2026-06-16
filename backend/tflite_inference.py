#!/usr/bin/env python3
"""
TensorFlow Lite Inference Service for Pothole Detection
Uses YOLOv8 Small model for pothole detection from images
"""

import sys
import json
import base64
import cv2
import numpy as np
from io import BytesIO
from PIL import Image
from pathlib import Path

# Try to import TFLite
try:
    import tensorflow as tf
    from tensorflow import lite
    HAS_TFLITE = True
except ImportError:
    HAS_TFLITE = False
    print("Warning: TensorFlow not installed. Install with: pip install tensorflow", file=sys.stderr)

class PotholeDetector:
    """Pothole detection using YOLOv8 Small TFLite model"""
    
    def __init__(self, model_path=None):
        """
        Initialize the detector
        
        Args:
            model_path: Path to .tflite model. If None, uses default location.
        """
        if model_path is None:
            # Default to best.tflite in assets/models
            model_path = Path(__file__).parent.parent / "assets" / "models" / "best.tflite"
        
        self.model_path = model_path
        self.interpreter = None
        self.input_details = None
        self.output_details = None
        self.input_size = 640
        self.confidence_threshold = 0.05
        self.iou_threshold = 0.45
        
        if HAS_TFLITE and self.model_path.exists():
            self._load_model()
        
    def _load_model(self):
        """Load TFLite model"""
        try:
            self.interpreter = lite.Interpreter(model_path=str(self.model_path))
            self.interpreter.allocate_tensors()
            self.input_details = self.interpreter.get_input_details()
            self.output_details = self.interpreter.get_output_details()
            print(f"[OK] Model loaded: {self.model_path}", file=sys.stderr)
        except Exception as e:
            print(f"[ERROR] Error loading model: {e}", file=sys.stderr)
            self.interpreter = None
    
    def preprocess(self, image):
        """
        Preprocess image for YOLO inference
        
        Args:
            image: numpy array (BGR)
            
        Returns:
            Preprocessed image tensor, original image size
        """
        original_height, original_width = image.shape[:2]
        
        # Resize to model input size
        image = cv2.resize(image, (self.input_size, self.input_size))
        
        # Normalize to [0, 1]
        image = image.astype(np.float32) / 255.0
        
        # Add batch dimension and reshape
        image = np.expand_dims(image, 0)
        
        return image, (original_width, original_height)
    
    def run_inference(self, image_tensor):
        """Run inference on preprocessed image"""
        if self.interpreter is None:
            return None
        
        try:
            self.interpreter.set_tensor(
                self.input_details[0]['index'], 
                image_tensor
            )
            self.interpreter.invoke()
            
            output = self.interpreter.get_tensor(
                self.output_details[0]['index']
            )
            return output
        except Exception as e:
            print(f"Inference error: {e}", file=sys.stderr)
            return None
    
    def postprocess(self, output, original_size):
        """
        Post-process YOLO output
        
        Args:
            output: Raw model output from TFLite
            original_size: (width, height) tuple
            
        Returns:
            List of detections with boxes and confidence
        """
        detections = []
        
        if output is None or len(output.shape) < 2:
            return detections
        
        original_width, original_height = original_size
        
        # Handle different output shapes
        # Multi-class (generic YOLO): [1, 84, 8400] -> transpose to [1, 8400, 84]
        # Single-class (pothole): [1, 5, 8400] -> transpose to [1, 8400, 5]
        
        if output.shape[1] in [5, 84] and output.shape[2] == 8400:
            # Transpose from [1, num_outputs, 8400] to [1, 8400, num_outputs]
            output = np.transpose(output, (0, 2, 1))
        
        predictions = output[0]  # Remove batch dimension
        
        # Determine if single-class or multi-class based on output width
        num_outputs = predictions.shape[1]
        is_single_class = (num_outputs == 5)  # [x, y, w, h, conf] only
        
        for pred in predictions:
            # YOLO format: [x_center, y_center, width, height, conf, ...]
            x_center = float(pred[0])
            y_center = float(pred[1])
            width = float(pred[2])
            height = float(pred[3])
            confidence = float(pred[4])
            
            if confidence < self.confidence_threshold:
                continue
            
            # For single-class models (pothole), confidence is final
            # For multi-class models, multiply with class confidence
            if is_single_class:
                class_id = 0  # Only class is "pothole"
                final_confidence = confidence
            else:
                # Multi-class: get class scores (indices 5 onwards)
                class_scores = pred[5:]
                if len(class_scores) > 0:
                    class_id = np.argmax(class_scores)
                    class_confidence = float(class_scores[class_id])
                    final_confidence = confidence * class_confidence
                else:
                    class_id = 0
                    final_confidence = confidence
            
            if final_confidence < self.confidence_threshold:
                continue
            
            # Convert from center to corner format and original image size
            # Coordinates are in 640x640 space, need to scale to original
            scale_x = original_width / self.input_size
            scale_y = original_height / self.input_size
            
            x = (x_center - width / 2) * scale_x
            y = (y_center - height / 2) * scale_y
            w = width * scale_x
            h = height * scale_y
            
            # Clamp to image bounds
            x = max(0, min(x, original_width))
            y = max(0, min(y, original_height))
            w = max(0, min(w, original_width - x))
            h = max(0, min(h, original_height - y))
            
            # Skip very small detections
            if w < 5 or h < 5:
                continue
            
            # Determine danger level
            area_ratio = (w * h) / (original_width * original_height)
            if final_confidence > 0.85 or area_ratio > 0.05:
                danger = "HIGH"
            elif final_confidence > 0.70 or area_ratio > 0.02:
                danger = "MEDIUM"
            else:
                danger = "LOW"
            
            detection = {
                "x": float(x),
                "y": float(y),
                "width": float(w),
                "height": float(h),
                "confidence": float(final_confidence),
                "class_id": int(class_id),
                "class_name": "pothole" if class_id == 0 else f"class_{class_id}",
                "danger_level": danger
            }
            
            detections.append(detection)
        
        return detections
    
    def detect(self, image_path_or_bytes):
        """
        Detect potholes in an image
        
        Args:
            image_path_or_bytes: Path to image file or image bytes
            
        Returns:
            Dict with detections or error
        """
        try:
            # Load image
            if isinstance(image_path_or_bytes, (str, Path)):
                image = cv2.imread(str(image_path_or_bytes))
            else:
                # Assume bytes/file-like object
                image = Image.open(BytesIO(image_path_or_bytes))
                image = cv2.cvtColor(np.array(image), cv2.COLOR_RGB2BGR)
            
            if image is None:
                return {"error": "Could not load image"}
            
            # Preprocess
            image_tensor, original_size = self.preprocess(image)
            
            # Inference
            output = self.run_inference(image_tensor)
            
            # Postprocess
            detections = self.postprocess(output, original_size)
            
            return {
                "success": True,
                "detections": detections,
                "image_size": original_size,
                "count": len(detections)
            }
        
        except Exception as e:
            return {"error": str(e)}


def main():
    """Command-line interface for testing"""
    if len(sys.argv) < 2:
        print("Usage: python tflite_inference.py <image_path>")
        sys.exit(1)
    
    image_path = sys.argv[1]
    
    try:
        detector = PotholeDetector()
        
        if detector.interpreter is None:
            sys.stderr.write("[ERROR] Model failed to load\n")
            sys.stderr.flush()
            print(json.dumps({
                "error": "Model not loaded",
                "simulated": True,
                "detections": []
            }))
            return
        
        # Run detection
        result = detector.detect(image_path)
        
        # Ensure result is JSON serializable
        if 'detections' in result:
            # Filter detections with high confidence and size
            result['detections'] = [d for d in result['detections'] if d.get('confidence', 0) > 0.25]
        
        print(json.dumps(result, default=str))
        sys.stdout.flush()
        
    except Exception as e:
        sys.stderr.write(f"[ERROR] Exception in main: {str(e)}\n")
        sys.stderr.flush()
        print(json.dumps({
            "error": str(e),
            "detections": []
        }))
        sys.stdout.flush()


if __name__ == "__main__":
    main()
