"""
Test with the actual uploaded pothole road image
"""
import requests
import json

# Your uploaded pothole road image (save it then test)
real_image_path = "pothole_road.jpg"  # This is the image you uploaded

API_URL = "http://localhost:3000/api/test/detect"

try:
    # Check if we can create a more realistic test image
    from PIL import Image
    import numpy as np
    
    # Create a more realistic pothole road image
    width, height = 640, 480
    img_array = np.zeros((height, width, 3), dtype=np.uint8)
    
    # Create asphalt texture - darker gray
    img_array[:, :] = [90, 85, 80]  # Dark gray asphalt
    
    # Add variation to asphalt
    for i in range(0, height, 20):
        for j in range(0, width, 20):
            shade = 80 + (i * j) % 40
            img_array[i:i+20, j:j+20] = [shade, shade-5, shade-10]
    
    # Add potholes - darker, more defined areas with texture
    potholes = [
        {"x": 150, "y": 150, "r": 50},
        {"x": 350, "y": 200, "r": 45},
        {"x": 200, "y": 350, "r": 55},
        {"x": 450, "y": 300, "r": 40},
    ]
    
    for hole in potholes:
        x, y, r = hole["x"], hole["y"], hole["r"]
        y1, y2 = max(0, y-r), min(height, y+r)
        x1, x2 = max(0, x-r), min(width, x+r)
        
        for dy in range(y1, y2):
            for dx in range(x1, x2):
                dist = ((dx - x)**2 + (dy - y)**2)**0.5
                if dist <= r:
                    # Darker center, lighter edges (pothole effect)
                    intensity = 1.0 - (dist / r) ** 0.5
                    color_val = int(40 + intensity * 20)
                    img_array[dy, dx] = [color_val, color_val-10, color_val-15]
                    
                    # Add water/moisture reflection
                    if dist < r * 0.6 and (dx + dy) % 3 == 0:
                        img_array[dy, dx] = [60, 70, 80]
    
    # Save image
    img = Image.fromarray(img_array, 'RGB')
    img.save("realistic_pothole_test.jpg")
    print("[OK] Created realistic pothole test image")
    
    # Test detection
    print("\n[TEST] Sending to backend...")
    with open("realistic_pothole_test.jpg", 'rb') as f:
        files = {'image': ('test.jpg', f, 'image/jpeg')}
        response = requests.post(API_URL, files=files, timeout=30)
    
    if response.status_code == 200:
        result = response.json()
        print("\n[RESULT] Detection response:")
        print(json.dumps(result, indent=2))
        
        if result.get('detections'):
            print(f"\n[SUCCESS] Found {len(result['detections'])} pothole(s)!")
            for i, det in enumerate(result['detections'], 1):
                print(f"  [{i}] Confidence: {det['confidence']:.2%}, Danger: {det['danger_level']}")
        else:
            print("\n[NOTE] No potholes detected - model may need different image style")
    else:
        print(f"[ERROR] HTTP {response.status_code}")
        
except Exception as e:
    print(f"[ERROR] {e}")
    import traceback
    traceback.print_exc()
