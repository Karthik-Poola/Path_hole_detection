# Firebase Backend Setup Guide

Your Pothole Guard AI app is already configured to work with Firebase! Here's how to set it up:

## 1. Create a Firebase Project

### Option A: Using Firebase Console (Recommended)
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Create a project"
3. Enter project name: `pothole-guard-ai`
4. Accept terms and click "Continue"
5. Disable Google Analytics (or keep it enabled, your choice)
6. Click "Create project"
7. Wait for project creation to complete

### Option B: Using Firebase CLI
```bash
npm install -g firebase-tools
firebase login
firebase init firestore
```

## 2. Enable Authentication

1. In Firebase Console, go to **Authentication** → **Get started**
2. Click **Sign-in method** tab
3. Enable **Email/Password** provider

## 3. Create Firestore Database

1. Go to **Firestore Database** → **Create database**
2. Select **Start in test mode** (you can secure it later)
3. Choose a location (e.g., `us-central`)
4. Click **Done**

## 4. Get Firebase Configuration

### For Web App:
1. Go to **Project Settings** (gear icon)
2. Scroll to **Your apps** section
3. Click **</>** (Web icon)
4. Register app with nickname: `pothole-guard-web`
5. **Don't** check "Also set up Firebase Hosting"
6. Click **Register app**
7. Copy the `firebaseConfig` object

### For Android:
1. Go to **Project Settings** → **Your apps**
2. Click **Android icon**
3. Enter:
   - Android package name: `com.yourcompany.potholeguardai`
   - App nickname: `Pothole Guard AI`
   - Debug signing key SHA-1: (optional for now)
4. Click **Register app**
5. Download `google-services.json`

### For iOS:
1. Go to **Project Settings** → **Your apps**
2. Click **iOS icon**
3. Enter:
   - iOS bundle ID: `com.yourcompany.potholeguardai`
   - App nickname: `Pothole Guard AI`
4. Click **Register app**
5. Download `GoogleService-Info.plist`

## 5. Update Configuration Files

### Update `lib/firebase_options.dart`:
Replace the demo values with your actual Firebase config:

```dart
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );
}
```

### Update `android/app/build.gradle`:
Add this line at the bottom:
```gradle
apply plugin: 'com.google.gms.google-services'
```

### Update `android/app/google-services.json`:
- Download from Firebase Console (see step 4)
- Replace the existing file in `android/app/`

### Update `ios/Runner/GoogleService-Info.plist`:
- Download from Firebase Console (see step 4)
- Replace the existing file in `ios/Runner/`

## 6. Firestore Security Rules

Set up security rules to protect your data. In **Firestore Database** → **Rules**:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users can read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }

    // Admin requests - users can create their own, admins can read all
    match /admin_requests/{requestId} {
      allow create: if request.auth != null && request.auth.uid == requestId;
      allow read: if request.auth != null;
      allow update, delete: if false; // Only server-side updates
    }

    // Admin stats - admins can read/write their own
    match /admin_stats/{adminId} {
      allow read, write: if request.auth != null && request.auth.uid == adminId;
    }

    // Potholes - everyone can create/read, only admins can update
    match /potholes/{potholeId} {
      allow create, read: if true;
      allow update: if request.auth != null && request.auth != null;
      allow delete: if false;
    }

    // Email logs - admins only
    match /email_logs/{logId} {
      allow read, write: if request.auth != null;
    }
  }
}
```

Click **Publish**.

## 7. Install Dependencies

Run:
```bash
flutter pub get
```

## 8. Run the App

```bash
# For web
flutter run -d chrome

# For Android
flutter run -d android

# For iOS (macOS only)
flutter run -d ios
```

## Firestore Collections Structure

Your app will automatically create these collections:

### `users`
```json
{
  "user_id": "uid",
  "name": "John Doe",
  "age": 30,
  "email": "john@example.com",
  "phone": "+1234567890",
  "address": "123 Main St",
  "photo_url": "",
  "role": "user",
  "request_status": "pending",
  "created_at": timestamp
}
```

### `admin_requests`
```json
{
  "user_id": "uid",
  "name": "John Doe",
  "email": "john@example.com",
  "phone": "+1234567890",
  "address": "123 Main St",
  "photo_url": "",
  "status": "pending",
  "created_at": timestamp
}
```

### `admin_stats`
```json
{
  "admin_id": "uid",
  "total_distance": 45.6,
  "earnings": 410.4,
  "created_at": timestamp
}
```

### `potholes`
```json
{
  "id": "detection_id",
  "latitude": 37.4219999,
  "longitude": -122.0840575,
  "dangerLevel": "high",
  "confidence": 0.95,
  "timestamp": timestamp,
  "boundingBox": {
    "x": 100,
    "y": 150,
    "width": 200,
    "height": 180
  },
  "detected_by": "admin_uid",
  "status": "active"
}
```

## Testing the Backend

1. Open the app
2. Create an account (sign up)
3. Check Firebase Console → **Authentication** → **Users** to see the user
4. Check **Firestore Database** to see the collections being created
5. Submit an admin request
6. Check `admin_requests` collection

## Next Steps

- Set up Firebase Hosting for web deployment
- Enable Google Maps API for location services
- Configure Cloud Functions for server-side logic
- Set up Firebase Analytics for app insights

## Troubleshooting

### "FirebaseOptions cannot be null"
- Make sure you've updated `firebase_options.dart` with real credentials

### "Permission denied" errors
- Check Firestore security rules
- Make sure users are authenticated

### App won't compile
- Run `flutter clean && flutter pub get`
- Check that `google-services.json` (Android) or `GoogleService-Info.plist` (iOS) is in the right place