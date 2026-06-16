"""
Test the uploaded road image against the deployed pothole detection model
"""
import requests
import json
from pathlib import Path

print("=" * 70)
print("TESTING POTHOLE DETECTION ON YOUR ROAD IMAGE")
print("=" * 70)

# Path to the uploaded image
image_path = "pothole_road.jpg"  # User's uploaded image

# Check if image exists
if not Path(image_path).exists():
    print(f"\n[NOTE] Image file not found at {image_path}")
    print("The image should be saved from your browser upload.")
    print("\nTo test manually:")
    print("1. Open: file:///p:/pothole_app/web_test_detector.html")
    print("2. Click 'Choose Image'")
    print("3. Select your road image")
    print("4. View detection results")
    exit(0)

print(f"\nTesting image: {image_path}")

# Test with backend API
API_URL = "http://localhost:3000/api/test/detect"

try:
    with open(image_path, 'rb') as f:
        files = {'image': f}
        print("\n[SENDING] Image to model for analysis...")
        response = requests.post(API_URL, files=files, timeout=30)
    
    if response.status_code == 200:
        result = response.json()
        print("\n[RESULTS] Detection Analysis:")
        print("=" * 70)
        
        detections = result.get('detections', [])
        
        if detections:
            print(f"\n✓ FOUND {len(detections)} POTHOLE(S)\n")
            
            for i, det in enumerate(detections, 1):
                print(f"Pothole #{i}:")
                print(f"  Location: ({det['x']:.0f}, {det['y']:.0f})")
                print(f"  Size: {det['width']:.0f}x{det['height']:.0f} pixels")
                print(f"  Confidence: {det['confidence']*100:.1f}%")
                print(f"  Risk Level: {det['danger_level']} 🔴" if det['danger_level']=='HIGH' else f"  Risk Level: {det['danger_level']} 🟠" if det['danger_level']=='MEDIUM' else f"  Risk Level: {det['danger_level']} 🟢")
                print()
            
            # Summary
            high_risk = len([d for d in detections if d['danger_level'] == 'HIGH'])
            medium_risk = len([d for d in detections if d['danger_level'] == 'MEDIUM'])
            low_risk = len([d for d in detections if d['danger_level'] == 'LOW'])
            
            print("=" * 70)
            print("SUMMARY:")
            print(f"  Total Detected: {len(detections)}")
            print(f"  High Risk: {high_risk} 🔴")
            print(f"  Medium Risk: {medium_risk} 🟠")
            print(f"  Low Risk: {low_risk} 🟢")
            print("\n✓ SYSTEM WORKING! Model successfully detected potholes")
            
        else:
            print("⚠ No potholes detected by model")
            print("\nThis could mean:")
            print("  • Model confidence threshold is too high")
            print("  • Need to retrain with more real pothole data")
            print("  • Image quality/contrast affects detection")
            
    else:
        print(f"[ERROR] Backend returned: HTTP {response.status_code}")
        print(response.text)
        
except requests.exceptions.ConnectionError:
    print("[ERROR] Cannot connect to backend on port 3000")
    print("Make sure Node.js server is running:")
    print("  cd p:\\pothole_app\\backend")
    print("  node server.js")
except FileNotFoundError:
    print(f"[ERROR] Image not found: {image_path}")
except Exception as e:
    print(f"[ERROR] {e}")

print("\n" + "=" * 70)
