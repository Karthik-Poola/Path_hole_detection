# Pothole Guard AI - Use Cases

This document details all use cases shown in the system use case diagram, mapped to the Pothole Guard AI project implementation.

---

## Actors

### 1. **Vehicle Driver**
A regular user who drives vehicles and can receive real-time pothole alerts while navigating. They can:
- Start navigation and trigger the detection system
- Receive alerts about detected potholes on their route
- View pothole information on the map

**Related Project Files:**
- `lib/screens/home.dart` - Main home screen with navigation options
- `lib/screens/map.dart` - Map-based pothole visualization
- `lib/services/api_service.dart` - Fetches pothole warnings
- `lib/models/pothole_model.dart` - Pothole data structure

---

### 2. **AI Detection System**
The core intelligent system that processes camera feed and identifies potholes. It:
- Captures road video from the device camera
- Detects potholes using YOLOv8 model
- Captures GPS location data
- Uploads data to cloud storage

**Related Project Files:**
- `lib/services/tflite_service.dart` - YOLOv8 model inference pipeline
- `lib/services/camera_service.dart` - Camera frame capture
- `assets/models/best.tflite` - TensorFlow Lite YOLOv8 model
- `lib/services/firestore_service.dart` - Cloud data storage
- `backend/simple_pothole_detector.py` - Detection helper

---

### 3. **Government Authority (RTA)**
Road and Transport Authority personnel responsible for road maintenance. They:
- View detected potholes on a map interface
- Assign repair work to maintenance teams
- Update the status of ongoing repairs

**Related Project Files:**
- `lib/screens/map.dart` - Interactive pothole map visualization
- `lib/screens/admin.dart` - Admin dashboard for managing repairs
- `lib/screens/owner.dart` - Owner/RTA oversight dashboard
- `lib/services/firestore_service.dart` - Repair status management
- `backend/server.js` - API endpoints for repair assignment

---

### 4. **Admin**
System administrators who manage users and generate reports. They:
- Manage user accounts and roles
- Generate statistical reports
- Monitor system activity and statistics

**Related Project Files:**
- `lib/screens/admin.dart` - Admin control panel
- `lib/services/firestore_service.dart` - User and activity tracking
- `backend/server.js` - User management and reporting endpoints
- `lib/screens/owner.dart` - Statistical dashboard

---

## Use Cases

### UC-1: Start Navigation
**Actor:** Vehicle Driver  
**Description:** User initiates navigation mode in the app to begin their journey.  
**Precondition:** User is logged in and the app is running.  
**Main Flow:**
1. User opens the app
2. User selects "Start Navigation" or similar option from home screen
3. App initializes camera and detection system
4. Real-time pothole detection begins

**Alternative Flow:**
- If camera permissions are not granted, prompt user to enable permissions
- If location services are disabled, prompt user to enable GPS

**Postcondition:** Detection system is active and monitoring for potholes.

**Related Implementation:**
- `lib/screens/home.dart` - Navigation triggers
- `lib/services/tflite_service.dart` - Detection initialization
- `lib/services/camera_service.dart` - Camera activation

---

### UC-2: Capture Road Video
**Actor:** AI Detection System  
**Description:** The system continuously captures video frames from the device camera while the app is in detection mode.  
**Precondition:** Navigation has been started and camera permissions are granted.  
**Main Flow:**
1. Camera feed is streamed from device camera
2. Frames are captured at regular intervals (typically 30 FPS)
3. Each frame is preprocessed and prepared for model inference
4. Frames are queued for pothole detection

**Postcondition:** Video frames are available for detection processing.

**Related Implementation:**
- `lib/services/camera_service.dart` - Camera frame capture
- `lib/services/tflite_service.dart` - Frame preprocessing and queue management

---

### UC-3: Detect Pothole using YOLOv8
**Actor:** AI Detection System  
**Description:** The core machine learning model processes captured frames to detect potholes.  
**Precondition:** Video frames are being captured and queued.  
**Main Flow:**
1. TensorFlow Lite YOLOv8 model receives preprocessed frame
2. Model runs inference on the frame
3. Raw predictions are extracted (bounding boxes, confidence scores, classes)
4. Non-Max Suppression (NMS) is applied to filter overlapping detections
5. Detections are normalized and filtered by confidence threshold
6. Danger level (LOW, MEDIUM, HIGH) is assigned based on bounding box size

**Alternative Flow:**
- If model confidence is below threshold, detection is discarded
- If multiple overlapping detections exist, NMS selects the highest confidence

**Postcondition:** Pothole detections are ready for geolocation and storage.

**Related Implementation:**
- `lib/services/tflite_service.dart` - Complete detection pipeline
- `assets/models/best.tflite` - Pre-trained YOLOv8 model
- `lib/models/pothole_model.dart` - Danger level classification

---

### UC-4: Get GPS Location
**Actor:** AI Detection System  
**Description:** The system captures the precise geographic location when a pothole is detected.  
**Precondition:** A pothole has been detected.  
**Main Flow:**
1. GPS location service is queried
2. Current latitude and longitude are retrieved
3. Accuracy information is captured (if available)
4. Timestamp is recorded

**Alternative Flow:**
- If GPS signal is weak, use last known location
- If location services are disabled, store detection without coordinates (fallback)

**Postcondition:** Pothole detection has associated location data.

**Related Implementation:**
- `lib/services/geolocator_service.dart` - GPS data retrieval
- `lib/models/pothole_model.dart` - Location fields (latitude, longitude)

---

### UC-5: Upload Pothole Data to Cloud
**Actor:** AI Detection System  
**Description:** Pothole detections with location and metadata are uploaded to cloud storage.  
**Precondition:** Pothole has been detected with location data.  
**Main Flow:**
1. Pothole detection record is created with:
   - Bounding box coordinates
   - Confidence score
   - Danger level
   - GPS location
   - Timestamp
   - Device info (optional)
2. Record is uploaded to Firebase Firestore
3. Upload acknowledgment is received

**Alternative Flow:**
- If internet connection is unavailable, cache locally and sync when online
- If Firebase is unavailable, use backend API fallback

**Postcondition:** Pothole data is stored in cloud database and available to other actors.

**Related Implementation:**
- `lib/services/firestore_service.dart` - Cloud data storage
- `lib/services/api_service.dart` - Backend API fallback
- `lib/models/pothole_model.dart` - Data structure
- `backend/server.js` - Backend storage endpoints

---

### UC-6: Receive Pothole Alert
**Actor:** Vehicle Driver  
**Description:** User receives a real-time alert about a pothole detected nearby on their route.  
**Precondition:** Another user has detected a pothole and uploaded data to the cloud. Current user is navigating.  
**Main Flow:**
1. System checks for nearby pothole detections from the database
2. If pothole is within alert radius (e.g., 1 km), alert is triggered
3. Notification is displayed to user (visual/audio alert)
4. Alert includes pothole location and danger level

**Alternative Flow:**
- If multiple potholes exist nearby, prioritize by danger level (HIGH > MEDIUM > LOW)
- If user dismisses alert, it's not shown again for that pothole

**Postcondition:** User is aware of road hazards ahead.

**Related Implementation:**
- `lib/services/nearby_pothole_service.dart` - Proximity calculation
- `lib/services/notification_service.dart` - Alert delivery
- `lib/screens/home.dart` - Alert display
- `backend/server.js` - Warning check endpoints

---

### UC-7: View Potholes on Map
**Actor:** Government Authority (RTA)  
**Description:** RTA personnel view all detected potholes plotted on an interactive map.  
**Precondition:** RTA/Admin user is logged in.  
**Main Flow:**
1. User navigates to map view
2. System fetches all pothole records from database
3. Potholes are plotted as markers on the map:
   - Color-coded by danger level (RED = HIGH, YELLOW = MEDIUM, GREEN = LOW)
   - Marker shows basic info (location, danger level)
4. User can click/tap marker to view full details
5. User can filter by danger level, date range, or area

**Postcondition:** RTA has visual overview of road maintenance needs.

**Related Implementation:**
- `lib/screens/map.dart` - Map interface
- `lib/services/firestore_service.dart` - Fetch pothole data
- `lib/services/map_service.dart` - Marker rendering and interaction
- `flutter_map` package - Map display

---

### UC-8: Assign Repair Work
**Actor:** Government Authority (RTA)  
**Description:** RTA personnel assign repair jobs to maintenance teams for detected potholes.  
**Precondition:** Pothole has been detected and is visible on map.  
**Main Flow:**
1. User selects a pothole from the map
2. User initiates repair assignment workflow
3. User selects maintenance team/contractor
4. User sets priority and deadline (optional)
5. Repair assignment is created and stored
6. Assigned team receives notification

**Alternative Flow:**
- If repair is already assigned, show update/reassign option
- If no teams available, save as pending assignment

**Postcondition:** Maintenance team has repair task in their queue.

**Related Implementation:**
- `lib/screens/map.dart` - Pothole selection
- `lib/screens/admin.dart` - Assignment workflow
- `lib/services/firestore_service.dart` - Store assignment records
- `backend/server.js` - Assignment management endpoints

---

### UC-9: Update Repair Status
**Actor:** Government Authority (RTA)  
**Description:** RTA personnel track and update the status of ongoing repair work.  
**Precondition:** Repair has been assigned.  
**Main Flow:**
1. User opens repair assignment details
2. Status is updated through workflow states:
   - ASSIGNED → IN_PROGRESS → COMPLETED
3. Optional: Add notes or photos of repair work
4. Optional: Update completion date
5. Status change is logged with timestamp

**Alternative Flow:**
- Status can be marked as CANCELLED or ON_HOLD
- Photos/evidence can be attached at completion

**Postcondition:** Repair history is updated and pothole status is resolved (if completed).

**Related Implementation:**
- `lib/screens/admin.dart` - Status update interface
- `lib/services/firestore_service.dart` - Update repair records
- `backend/server.js` - Repair status endpoints

---

### UC-10: Manage Users
**Actor:** Admin  
**Description:** System administrators manage user accounts, roles, and permissions.  
**Precondition:** Admin user is logged in.  
**Main Flow:**
1. Admin navigates to user management interface
2. Admin can:
   - View all users with their roles
   - Create new user accounts
   - Assign/modify user roles (User, Admin, Owner)
   - Enable/disable user accounts
   - Reset user credentials (if needed)
3. Changes are saved to Firebase Auth and Firestore

**Alternative Flow:**
- User self-registration may be enabled/disabled
- Role changes may require approval workflow

**Postcondition:** User accounts and roles are properly configured in the system.

**Related Implementation:**
- `lib/screens/admin.dart` - User management UI
- `lib/services/auth_service.dart` - Firebase Auth integration
- `lib/services/firestore_service.dart` - User profile storage
- `backend/server.js` - User management endpoints

---

### UC-11: Generate Reports
**Actor:** Admin  
**Description:** Admins and stakeholders generate statistical reports on pothole detection and repair activities.  
**Precondition:** Admin user is logged in. System has pothole and repair data.  
**Main Flow:**
1. Admin selects report type:
   - Detection statistics (count by date, location, severity)
   - Repair completion rate
   - User activity reports
   - Geographic heat maps
2. Optional: Apply filters (date range, location, danger level)
3. Report is generated from aggregated data
4. Report can be viewed or exported (PDF/CSV)

**Postcondition:** Stakeholders have data-driven insights into road maintenance performance.

**Related Implementation:**
- `lib/screens/owner.dart` - Analytics/reporting dashboard
- `lib/services/analytics_service.dart` - Report generation
- `lib/services/firestore_service.dart` - Data aggregation
- `backend/server.js` - Report endpoints

---

## Use Case Dependencies and Interactions

### Primary Flow (Detection → Storage → Alert)
```
Start Navigation 
    ↓
Capture Road Video 
    ↓
Detect Pothole using YOLOv8 
    ↓
Get GPS Location 
    ↓
Upload Pothole Data to Cloud 
    ↓
Receive Pothole Alert (for other drivers)
```

### Secondary Flow (Management → Resolution)
```
View Potholes on Map 
    ↓
Assign Repair Work 
    ↓
Update Repair Status 
    ↓
[Repair Complete]
```

### Support Flow (Administration)
```
Manage Users 
    ↓
Generate Reports 
    ↓
[Insights for Decision Making]
```

---

## System Requirements Derived from Use Cases

1. **Real-time Detection:** System must process frames at sufficient speed (30+ FPS)
2. **Location Accuracy:** GPS data must be accurate within 10 meters
3. **Cloud Synchronization:** Data upload within 5-10 seconds of detection
4. **Offline Capability:** System functions even without immediate internet
5. **Push Notifications:** Alert delivery within 1-2 seconds of nearby pothole detection
6. **Role-based Access:** Different UI/permissions for User, Admin, and Owner roles
7. **Data Persistence:** All detections and repairs logged for audit trail

---

## Testing Strategy

- **UC-1 to UC-5:** Test with sample roads and verify detection/upload accuracy
- **UC-6:** Test alert delivery with simulated nearby potholes
- **UC-7 to UC-9:** Test RTA workflows in staging environment
- **UC-10 to UC-11:** Test admin operations with test user accounts

---

## Future Enhancements

1. Mobile work order system for repair teams (UC-8, UC-9)
2. Photo evidence attachment at detection and repair stages
3. ML model auto-retraining from user feedback
4. Integration with city infrastructure management systems
5. Predictive maintenance scheduling
6. IoT sensor integration for validation
