#!/usr/bin/env python3
"""
Advanced Pothole Detector - Professional-grade detection using multi-scale analysis
Inspired by Roboflow and other proven pothole detection systems
"""

import sys
import json
import cv2
import numpy as np

class SimplePotholeDetector:
    def __init__(self):
        # Optimized thresholds based on professional models
        self.darkness_threshold = 110  # Lower threshold for better detection
        self.min_area = 80  # Smaller minimum size
        self.max_area_ratio = 0.25  # Allow larger potholes
        self.darkness_score_min = 0.15  # Lower darkness requirement
        self.circularity_min = 0.4  # Allow more varied shapes
        
    def detect(self, image_path):
        """Detect potholes using multi-scale analysis"""
        try:
            image = cv2.imread(str(image_path))
            if image is None:
                return {"error": "Could not load image"}
            
            h, w = image.shape[:2]
            
            # Preprocess image for better detection
            gray = self._preprocess(image)
            
            # Multi-scale detection
            detections = []
            detections.extend(self._detect_at_scale(gray, h, w, scale=1.0))
            detections.extend(self._detect_at_scale(gray, h, w, scale=0.7))
            detections.extend(self._detect_at_scale(gray, h, w, scale=1.3))
            
            # Remove duplicates
            detections = self._remove_duplicates(detections)
            
            # Sort by confidence
            detections.sort(key=lambda x: x['confidence'], reverse=True)
            
            return {
                "success": True,
                "detections": detections,
                "image_size": (w, h),
                "count": len(detections),
                "method": "image_processing"
            }
        
        except Exception as e:
            return {"error": str(e)}
    
    def _preprocess(self, image):
        """Preprocess image for better contrast and clarity"""
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        
        # Contrast normalization (CLAHE)
        clahe = cv2.createCLAHE(clipLimit=3.0, tileGridSize=(8, 8))
        gray = clahe.apply(gray)
        
        # Slight blur to reduce noise
        gray = cv2.GaussianBlur(gray, (3, 3), 0)
        
        return gray
    
    def _detect_at_scale(self, gray, h, w, scale=1.0):
        """Detect potholes at a specific scale"""
        detections = []
        
        # Resize for this scale
        if scale != 1.0:
            scaled_gray = cv2.resize(gray, (int(w * scale), int(h * scale)))
            scale_h, scale_w = scaled_gray.shape
            scale_factor = scale
        else:
            scaled_gray = gray
            scale_h, scale_w = h, w
            scale_factor = 1.0
        
        # Multi-level thresholding for dark regions
        for threshold in [self.darkness_threshold, self.darkness_threshold + 10, self.darkness_threshold - 10]:
            _, dark = cv2.threshold(scaled_gray, int(threshold), 255, cv2.THRESH_BINARY_INV)
            
            # Advanced morphology
            kernel_close = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
            kernel_open = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
            
            dark = cv2.morphologyEx(dark, cv2.MORPH_CLOSE, kernel_close, iterations=2)
            dark = cv2.morphologyEx(dark, cv2.MORPH_OPEN, kernel_open, iterations=1)
            
            # Find contours
            contours, _ = cv2.findContours(dark, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
            
            for cnt in contours:
                detection = self._process_contour(cnt, scaled_gray, scale_h, scale_w, scale_factor, threshold)
                if detection:
                    detections.append(detection)
        
        return detections
    
    def _process_contour(self, cnt, gray, h, w, scale_factor, threshold):
        """Process a single contour and return detection if valid"""
        area = cv2.contourArea(cnt)
        
        # Size filtering
        min_area = self.min_area
        max_area = h * w * self.max_area_ratio
        if area < min_area or area > max_area:
            return None
        
        x, y, bw, bh = cv2.boundingRect(cnt)
        
        # Dimension filtering
        if bw < 5 or bh < 5 or bw > w * 0.8 or bh > h * 0.8:
            return None
        
        # Aspect ratio - allow more variation
        aspect = float(bw) / bh if bh > 0 else 0
        if aspect > 4 or aspect < 0.25:
            return None
        
        # Circularity check
        perimeter = cv2.arcLength(cnt, True)
        if perimeter < 1:
            return None
        circularity = 4 * np.pi * area / (perimeter ** 2)
        if circularity < self.circularity_min:
            return None
        
        # Darkness scoring
        mask = np.zeros(gray.shape, dtype=np.uint8)
        cv2.drawContours(mask, [cnt], 0, 255, -1)
        region_gray = gray[mask > 0]
        
        if len(region_gray) == 0:
            return None
        
        darkness = np.mean(region_gray)
        darkness_score = max(0, (255 - darkness) / 255.0)
        
        if darkness_score < self.darkness_score_min:
            return None
        
        # Surface variance (texture analysis)
        variance = np.var(region_gray)
        
        # Detect sharpness (edges within pothole)
        edges = cv2.Canny(gray[y:y+bh, x:x+bw] if y+bh <= gray.shape[0] and x+bw <= gray.shape[1] else gray, 50, 150)
        edge_ratio = np.count_nonzero(edges) / (bw * bh + 1)
        
        # Adjust confidence based on multiple factors
        confidence = darkness_score
        confidence *= (0.7 + 0.3 * min(circularity, 1.0))  # Circularity bonus
        confidence *= (0.8 + 0.2 * min(variance / 255, 1.0))  # Variance bonus
        confidence = float(np.clip(confidence, 0, 1))
        
        # Risk assessment
        area_ratio = area / (h * w)
        if area_ratio > 0.05 or darkness_score > 0.75:
            danger = "HIGH"
        elif area_ratio > 0.015 or darkness_score > 0.55:
            danger = "MEDIUM"
        else:
            danger = "LOW"
        
        return {
            "x": float(x / scale_factor),
            "y": float(y / scale_factor),
            "width": float(bw / scale_factor),
            "height": float(bh / scale_factor),
            "confidence": confidence,
            "class_id": 0,
            "class_name": "pothole",
            "danger_level": danger,
            "_circularity": float(circularity),
            "_darkness": float(darkness_score),
            "_area_ratio": float(area_ratio)
        }
    
    def _remove_duplicates(self, detections):
        """Remove duplicate detections using IoU"""
        if not detections:
            return []
        
        # Sort by confidence
        detections.sort(key=lambda x: x['confidence'], reverse=True)
        
        kept = []
        for det in detections:
            # Check if overlaps with existing detections
            is_duplicate = False
            for kept_det in kept:
                iou = self._calculate_iou(det, kept_det)
                if iou > 0.4:  # 40% overlap threshold
                    is_duplicate = True
                    break
            
            if not is_duplicate:
                kept.append(det)
        
        return kept
    
    def _calculate_iou(self, det1, det2):
        """Calculate Intersection over Union"""
        x1_min, y1_min = det1['x'], det1['y']
        x1_max = x1_min + det1['width']
        y1_max = y1_min + det1['height']
        
        x2_min, y2_min = det2['x'], det2['y']
        x2_max = x2_min + det2['width']
        y2_max = y2_min + det2['height']
        
        # Intersection
        xi_min = max(x1_min, x2_min)
        yi_min = max(y1_min, y2_min)
        xi_max = min(x1_max, x2_max)
        yi_max = min(y1_max, y2_max)
        
        if xi_max < xi_min or yi_max < yi_min:
            return 0.0
        
        intersection = (xi_max - xi_min) * (yi_max - yi_min)
        union = (det1['width'] * det1['height']) + (det2['width'] * det2['height']) - intersection
        
        return intersection / union if union > 0 else 0

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(json.dumps({"error": "No image path"}))
        sys.exit(1)
    
    detector = SimplePotholeDetector()
    result = detector.detect(sys.argv[1])
    print(json.dumps(result))
