#!/usr/bin/env python3
import requests
import json

print("Testing improved pothole detection API...")

with open('backend/test_advanced.jpg', 'rb') as f:
    files = {'image': f}
    response = requests.post('http://localhost:3000/api/test/detect', files=files, timeout=10)
    print(f'Status: {response.status_code}')
    print(f'Response text: {response.text[:500]}')
    
    if response.status_code == 200:
        data = response.json()
        print(f'Total detections: {data.get("count", 0)}')
        print(f'Method: {data.get("method", "unknown")}')
        print(f'\nDetections:')
        for i, det in enumerate(data.get('detections', []), 1):
            print(f'  {i}. Position: ({det["x"]:.1f}, {det["y"]:.1f})')
            print(f'     Size: {det["width"]:.1f} x {det["height"]:.1f}')
            print(f'     Confidence: {det["confidence"]:.2%}')
            print(f'     Danger: {det["danger_level"]}')
