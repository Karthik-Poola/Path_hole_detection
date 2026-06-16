# PotholeGuard Backend API

This is the Node.js backend API for the PotholeGuard AI Flutter app.

## Features

- User authentication and profile management
- Role-based access control (user, admin, owner)
- Pothole detection and reporting
- Admin earnings tracking
- Email notifications to RTO
- Firebase Firestore integration

## Setup

1. Install dependencies:
   ```bash
   npm install
   ```

2. Configure environment variables in `.env`:
   - `PORT`: Server port (default: 3000)
   - `FIREBASE_STORAGE_BUCKET`: Firebase storage bucket URL
   - `EMAIL_USER`: Gmail address for sending emails
   - `EMAIL_PASS`: Gmail app password

3. Ensure `serviceAccountKey.json` is present (Firebase service account key)

4. Start the server:
   ```bash
   npm start
   ```
   Or for development with auto-reload:
   ```bash
   npm run dev
   ```

## API Endpoints

### Authentication
- `POST /api/auth/register` - Register new user
- `GET /api/auth/profile` - Get user profile
- `PUT /api/auth/profile` - Update user profile

### Roles & Admin
- `POST /api/roles/assign` - Assign role (owner only)
- `GET /api/roles/users` - Get all users (owner/admin)
- `POST /api/admin-requests` - Submit admin request
- `GET /api/admin-requests` - Get pending requests (owner)
- `PUT /api/admin-requests/:userId` - Approve/reject request

### Potholes
- `POST /api/potholes` - Add new pothole
- `GET /api/potholes` - Get all active potholes
- `GET /api/potholes/nearby` - Get nearby potholes
- `PUT /api/potholes/:potholeId` - Update pothole status

### Warnings & Stats
- `POST /api/warnings/check` - Check for pothole warnings
- `POST /api/stats/distance` - Update admin distance/earnings
- `GET /api/stats/:adminId/earnings` - Get admin earnings

### Email
- `POST /api/email/report` - Send report to RTO
- `PUT /api/email/resolve/:potholeId` - Mark pothole as resolved

## Authentication

All endpoints except registration require a Bearer token in the Authorization header:
```
Authorization: Bearer <firebase_id_token>
```

Get the token from Firebase Auth in your Flutter app.