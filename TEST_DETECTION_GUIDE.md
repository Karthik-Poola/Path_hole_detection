# 🧪 Pothole Detection Web Testing Guide

## Quick Start (3 Steps)

### Step 1: Install Dependencies
```bash
cd backend
npm install  # This will install multer
```

### Step 2: Start Backend Server
```bash
npm start
# Server will run on http://localhost:3000
```

### Step 3: Open Test Page
Open this file in your browser:
```
file:///p:/pothole_app/web_test_detector.html
```

---

## How to Use the Test Page

### 📸 Upload an Image
1. Click "Choose Image" or drag-and-drop a road image
2. The page will:
   - Send image to backend API
   - Run detection analysis
   - Display results with bounding boxes
   - Show statistics (total, high-risk, medium-risk, low-risk)

### ✅ Test Features
- **Real-time Detection**: Displays pothole locations with boxes
- **Danger Classification**: Shows HIGH/MEDIUM/LOW risk levels
- **Confidence Scores**: Displays detection confidence (70-100%)
- **Statistics**: Shows summary of detections
- **Image Drawing**: Bounding boxes drawn directly on image

### 🔄 Test Another Image
Click "Test Another Image" to go back and upload a new image

---

## Current Detection Behavior (Simulated)

**Right now the endpoint returns mock/simulated results:**
- 0-3 random potholes per image
- Confidence scores: 70-100%
- Danger levels: HIGH, MEDIUM, LOW (random)
- For demonstration only

---

## Integrating Real TFLite Detection ⭐

To use your actual `best.tflite` model instead of simulated results:

### Option 1: Python Flask Backend (Recommended)
Create `backend/detect_service.py`:
```python
from flask import Flask, request
import numpy as np
import cv2
from tflite_runtime.interpreter import Interpreter

app = Flask(__name__)
interpreter = Interpreter(model_path='../assets/models/best.tflite')
interpreter.allocate_tensors()

@app.route('/detect', methods=['POST'])
def detect():
    file = request.files['image']
    image = cv2.imdecode(np.frombuffer(file.read(), np.uint8), 1)
    
    # Preprocess (640x640)
    image = cv2.resize(image, (640, 640))
    image = image.astype(np.float32) / 255.0
    
    # Run inference
    input_details = interpreter.get_input_details()
    output_details = interpreter.get_output_details()
    interpreter.set_tensor(input_details[0]['index'], [image])
    interpreter.invoke()
    
    # Get results
    results = interpreter.get_tensor(output_details[0]['index'])
    
    # Parse detections
    detections = parse_yolo_results(results)
    return {'detections': detections}

if __name__ == '__main__':
    app.run(port=5000)
```

Then update Node.js backend to call this:
```javascript
// In /api/test/detect endpoint:
const pythonResponse = await fetch('http://localhost:5000/detect', {
  method: 'POST',
  body: formData
});
const detections = await pythonResponse.json();
```

### Option 2: Node.js + TensorFlow.js
```bash
npm install @tensorflow/tfjs-node @tensorflow/tfjs-core
```

Then load and run the model in the detection endpoint.

### Option 3: Call TensorFlow Lite CLI
Use subprocess to call `tflite_convert` or `tensorflow-lite` interpreter directly.

---

## File Structure

```
backend/
├── server.js              ← Main API server
├── uploads/              ← Temporary image uploads (auto-created)
├── package.json          ← Dependencies (now includes multer)
└── .env                  ← Your credentials

web_test_detector.html    ← Testing page (open in browser)
```

---

## Using Test Results in Your App

Once testing is complete and you're happy with results:

1. **Remove the test endpoint** from `server.js`
2. **Delete** `web_test_detector.html`
3. **Integrate detection** into your Flutter app's detection screen
4. **Results format** matches your app's expected format:
```json
{
  "detections": [
    {
      "x": 100,
      "y": 150,
      "width": 80,
      "height": 90,
      "confidence": 0.92,
      "danger_level": "HIGH"
    }
  ]
}
```

---

## Troubleshooting

**Backend won't start?**
```bash
npm install  # Make sure multer is installed
npm start
```

**Test page can't reach API?**
- Make sure backend is running on `http://localhost:3000`
- Check browser console for CORS errors
- Verify firewall isn't blocking port 3000

**Image upload fails?**
- Check file is JPEG or PNG
- File should be under 10MB
- Check browser console for error details

**No detections showing?**
- This is expected with simulated detection
- Integrate real TFLite model for actual results

---

## Clean Up Instructions

When you're done testing and want to remove this temporary feature:

1. **Delete test files:**
   ```bash
   rm web_test_detector.html
   ```

2. **Remove from backend** (`server.js`):
   - Delete the `/api/test/detect` endpoint
   - Delete the `simulateDetection()` function
   - Delete multer configuration (or keep for other features)
   - Remove `path` and `fs` imports (if not used elsewhere)

3. **Optional - Keep multer** if you plan to add image upload features later

4. **Update package.json** if you removed all multer usage

---

## API Endpoint Details

### `POST /api/test/detect`

**Request:**
```
Content-Type: multipart/form-data
Body: form data with 'image' file
```

**Response:**
```json
{
  "success": true,
  "detections": [
    {
      "x": 100,
      "y": 150,
      "width": 80,
      "height": 90,
      "confidence": 0.92,
      "danger_level": "HIGH"
    }
  ],
  "image_path": "road.jpg",
  "timestamp": "2026-03-29T14:30:00Z"
}
```

**Error Response:**
```json
{
  "error": "No image provided"
}
```

---

## Next Steps

1. ✅ Test with mock detections
2. 🔧 Integrate real TFLite model
3. 📱 Remove test page when ready
4. 🚀 Deploy with real detection

---

**Questions?** Check the backend console logs for detailed error messages.
