"""
Test pothole detection with the uploaded road image
"""
import requests
import json
from pathlib import Path
import sys

# Fix encoding for Windows
sys.stdout.reconfigure(encoding='utf-8') if hasattr(sys.stdout, 'reconfigure') else None

# Backend endpoint
API_URL = "http://localhost:3000/api/test/detect"

# Create a simple test image (pothole road pattern)
# Using PIL to create a realistic-looking image
try:
    from PIL import Image, ImageDraw
    import numpy as np
    
    # Create an image that simulates a pothole road
    width, height = 640, 480
    img = Image.new('RGB', (width, height), color='gray')
    draw = ImageDraw.Draw(img)
    
    # Draw asphalt texture (dark gray)
    for i in range(0, width, 40):
        for j in range(0, height, 40):
            shade = 100 + (i + j) % 30
            draw.rectangle([i, j, i+40, j+40], fill=(shade, shade, shade))
    
    # Draw potholes as dark circular areas with water reflections
    potholes = [
        (150, 150, 50),   # x, y, radius
        (350, 200, 45),
        (200, 350, 55),
        (450, 300, 40),
        (100, 280, 35),
    ]
    
    for x, y, r in potholes:
        # Pothole main area
        draw.ellipse([x-r, y-r, x+r, y+r], fill=(30, 30, 40))
        # Water reflection
        draw.ellipse([x-r//2, y-r//2, x+r//4, y], fill=(80, 100, 120))
    
    # Draw some road markings
    for i in range(0, height, 100):
        draw.rectangle([width//2-5, i, width//2+5, i+50], fill=(255, 255, 0))
    
    # Save image
    img_path = Path("pothole_test_image.jpg")
    img.save(str(img_path))
    print("[OK] Created test image: " + str(img_path))
    
    # Test detection
    print("\nTesting detection at: " + API_URL)
    print("Sending image to backend...")
    
    with open(str(img_path), 'rb') as f:
        files = {'image': ('pothole_test.jpg', f, 'image/jpeg')}
        
        try:
            response = requests.post(API_URL, files=files, timeout=30)
            
            if response.status_code == 200:
                result = response.json()
                print("\n[OK] Detection response received:")
                print(json.dumps(result, indent=2))
                
                if result.get('detections'):
                    num_detections = len(result['detections'])
                    print("\n[OK] Found " + str(num_detections) + " object(s)")
                    for i, det in enumerate(result['detections'], 1):
                        conf = det.get('confidence', 0)
                        print(f"  [{i}] Class: {det.get('class', 'unknown')}, Confidence: {conf:.2%}")
                else:
                    print("\n[WARNING] No detections found")
                    print("Note: This may be expected if the model is not trained on potholes yet")
            else:
                print("[ERROR] HTTP " + str(response.status_code))
                print(response.text)
                
        except requests.exceptions.ConnectionError:
            print("[ERROR] Connection failed: Backend not running on port 3000")
        except Exception as e:
            print("[ERROR] " + str(e))
    
except ImportError:
    print("PIL not available. Installing...")
    import subprocess
    subprocess.run(["pip", "install", "pillow", "-q"], check=True)
    print("Retry the script after PIL installation")
except Exception as e:
    print("[ERROR] " + str(e))
    import traceback
    traceback.print_exc()
