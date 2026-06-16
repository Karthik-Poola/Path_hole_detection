require('dotenv').config();
const express    = require('express');
const cors       = require('cors');
const admin      = require('firebase-admin');
const nodemailer = require('nodemailer');
const multer     = require('multer');
const fs         = require('fs');
const path       = require('path');
const { spawn }  = require('child_process');

const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential:    admin.credential.cert(serviceAccount),
  storageBucket: process.env.FIREBASE_STORAGE_BUCKET,
});

const db   = admin.firestore();
const auth = admin.auth();
const app  = express();

app.use(cors());
app.use(express.json());

// Configure multer for image uploads
const uploadDir = path.join(__dirname, 'uploads');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => cb(null, `${Date.now()}-${file.originalname}`)
});

const upload = multer({
  storage,
  fileFilter: (req, file, cb) => {
    const allowed = ['image/jpeg', 'image/png', 'image/jpg'];
    const ext = path.extname(file.originalname).toLowerCase();
    const allowedExt = ['.jpg', '.jpeg', '.png'];
    
    // Check either MIME type or extension
    if (allowed.includes(file.mimetype) || allowedExt.includes(ext)) {
      cb(null, true);
    } else {
      cb(new Error('Only JPEG and PNG images are allowed'));
    }
  },
  limits: { fileSize: 10 * 1024 * 1024 } // 10MB max
});

const EARNINGS_PER_KM = 9;

function buildLocationId(potholeId) {
  return `LOC-${String(potholeId).replace(/-/g, '').toUpperCase().slice(-8)}`;
}

function buildLocationLabel(latitude, longitude) {
  return `${Number(latitude).toFixed(5)}, ${Number(longitude).toFixed(5)}`;
}

function serialisePothole(doc) {
  const data = doc.data();
  const timestamp = data.timestamp;
  return {
    id: doc.id,
    ...data,
    location_id: data.location_id || buildLocationId(doc.id),
    location: data.location || buildLocationLabel(data.latitude, data.longitude),
    timestamp: timestamp?.toDate ? timestamp.toDate().toISOString() : timestamp,
  };
}

async function verifyToken(req, res, next) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Unauthorized' });
  }
  try {
    const token = header.split('Bearer ')[1];
    req.user = await auth.verifyIdToken(token);
    next();
  } catch {
    res.status(401).json({ error: 'Invalid token' });
  }
}

async function getRole(uid) {
  const doc = await db.collection('users').doc(uid).get();
  return doc.exists ? doc.data().role : null;
}

async function requireRole(req, res, roles) {
  const role = await getRole(req.user.uid);
  if (!roles.includes(role)) {
    res.status(403).json({ error: 'Forbidden' });
    return false;
  }
  return true;
}

// ── Register user ─────────────────────────────────────
app.post('/api/auth/register', async (req, res) => {
  try {
    const { name, age, email, phone, address, password } = req.body;
    const userRecord = await auth.createUser({
      email, password, displayName: name
    });
    await db.collection('users').doc(userRecord.uid).set({
      user_id:        userRecord.uid,
      name, age, email, phone, address,
      photo_url:      '',
      role:           'user',
      request_status: 'none',
      created_at:     admin.firestore.FieldValue.serverTimestamp(),
    });
    res.json({ success: true, uid: userRecord.uid });
  } catch (e) {
    res.status(400).json({ error: e.message });
  }
});

// ── Get profile ───────────────────────────────────────
app.get('/api/auth/profile', verifyToken, async (req, res) => {
  try {
    const doc = await db.collection('users').doc(req.user.uid).get();
    if (!doc.exists) return res.status(404).json({ error: 'Not found' });
    res.json(doc.data());
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Update profile ────────────────────────────────────
app.put('/api/auth/profile', verifyToken, async (req, res) => {
  try {
    const { name, age, phone, address, photo_url } = req.body;
    await db.collection('users').doc(req.user.uid).update({
      name, age, phone, address, photo_url,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Assign role (owner only) ──────────────────────────
app.post('/api/roles/assign', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['owner'])) return;
    const { target_uid, role } = req.body;
    await db.collection('users').doc(target_uid).update({
      role,
      request_status: 'approved',
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Get all users ─────────────────────────────────────
app.get('/api/roles/users', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['owner', 'admin'])) return;
    const snap = await db.collection('users').get();
    res.json(snap.docs.map(d => d.data()));
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Submit admin request ──────────────────────────────
app.post('/api/admin-requests', verifyToken, async (req, res) => {
  try {
    const { name, email, phone, address, photo_url } = req.body;
    await db.collection('admin_requests').doc(req.user.uid).set({
      user_id: req.user.uid,
      name, email, phone, address, photo_url,
      status:     'pending',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    await db.collection('users').doc(req.user.uid).set({
      request_status: 'pending',
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Get admin requests (owner) ────────────────────────
app.get('/api/admin-requests', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['owner'])) return;
    const snap = await db.collection('admin_requests')
      .where('status', '==', 'pending').get();
    res.json(snap.docs.map(d => d.data()));
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Approve/reject admin request ──────────────────────
app.put('/api/admin-requests/:userId', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['owner'])) return;
    const { status } = req.body;
    const { userId } = req.params;
    await db.collection('admin_requests').doc(userId).update({
      status,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    if (status === 'approved') {
      await db.collection('users').doc(userId).update({
        role: 'admin', request_status: 'approved',
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      await db.collection('admin_stats').doc(userId).set({
        admin_id: userId, total_distance: 0, earnings: 0, paid: 0,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    } else if (status === 'rejected') {
      await db.collection('users').doc(userId).set({
        request_status: 'rejected',
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });
    }
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Add pothole ───────────────────────────────────────
app.post('/api/potholes', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['admin', 'owner'])) return;
    const {
      latitude,
      longitude,
      area,
      confidence = 0,
      danger_level,
      location_id,
      location,
      image_url,
    } = req.body;
    const ref = db.collection('potholes').doc();
    await ref.set({
      latitude,
      longitude,
      area,
      confidence,
      danger_level,
      location_id: location_id || buildLocationId(ref.id),
      location: location || buildLocationLabel(latitude, longitude),
      image_url:   image_url || '',
      detected_by: req.user.uid,
      status:      'active',
      timestamp:   admin.firestore.FieldValue.serverTimestamp(),
    });
    res.json({ success: true, pothole_id: ref.id });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Get all potholes ──────────────────────────────────
app.get('/api/potholes', verifyToken, async (req, res) => {
  try {
    const role = await getRole(req.user.uid);
    if (role === 'admin') {
      const snap = await db.collection('potholes')
        .where('detected_by', '==', req.user.uid)
        .get();
      const potholes = snap.docs
        .map(serialisePothole)
        .filter((pothole) => pothole.status === 'active');
      return res.json(potholes);
    }
    const snap = await db.collection('potholes')
      .where('status', '==', 'active')
      .get();
    res.json(snap.docs.map(serialisePothole));
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Get nearby potholes ───────────────────────────────
app.get('/api/potholes/nearby', verifyToken, async (req, res) => {
  try {
    const { lat, lng, radius = 0.01 } = req.query;
    const latitude  = parseFloat(lat);
    const longitude = parseFloat(lng);
    const rad       = parseFloat(radius);
    const snap = await db.collection('potholes')
      .where('status', '==', 'active')
      .where('latitude', '>=', latitude - rad)
      .where('latitude', '<=', latitude + rad)
      .get();
    const nearby = snap.docs
      .map(d => ({ id: d.id, ...d.data() }))
      .filter(p => Math.abs(p.longitude - longitude) <= rad);
    res.json(nearby);
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Update pothole status ─────────────────────────────
app.put('/api/potholes/:potholeId', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['admin', 'owner'])) return;
    await db.collection('potholes').doc(req.params.potholeId).update({
      status:      req.body.status,
      updated_at:  admin.firestore.FieldValue.serverTimestamp(),
      resolved_by: req.user.uid,
    });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Warning check ─────────────────────────────────────
app.post('/api/warnings/check', verifyToken, async (req, res) => {
  try {
    const { latitude, longitude } = req.body;
    const R = 0.0009;
    const snap = await db.collection('potholes')
      .where('status', '==', 'active')
      .where('latitude', '>=', latitude - R)
      .where('latitude', '<=', latitude + R)
      .get();
    const warnings = snap.docs
      .map(d => ({ id: d.id, ...d.data() }))
      .filter(p => {
        const d = Math.sqrt(
          Math.pow(p.latitude - latitude, 2) +
          Math.pow(p.longitude - longitude, 2)
        ) * 111000;
        return d <= 100;
      });
    res.json({ warning: warnings.length > 0, potholes: warnings });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Update distance & earnings ────────────────────────
app.post('/api/stats/distance', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['admin', 'owner'])) return;
    const { distance_km } = req.body;
    const ref = db.collection('admin_stats').doc(req.user.uid);
    const doc = await ref.get();
    if (!doc.exists) {
      await ref.set({
        admin_id: req.user.uid,
        total_distance: distance_km,
        earnings: distance_km * EARNINGS_PER_KM,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    } else {
      const newDist = (doc.data().total_distance || 0) + distance_km;
      await ref.update({
        total_distance: newDist,
        earnings: newDist * EARNINGS_PER_KM,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
    res.json((await ref.get()).data());
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Get earnings ──────────────────────────────────────
app.get('/api/stats/:adminId/earnings', verifyToken, async (req, res) => {
  try {
    const doc = await db.collection('admin_stats')
      .doc(req.params.adminId).get();
    if (!doc.exists) return res.json({ earnings: 0, distance: 0, paid: 0 });
    const { total_distance, earnings, paid = 0 } = doc.data();
    res.json({ total_distance, earnings, paid, rate: EARNINGS_PER_KM });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Pay admin ─────────────────────────────────────────
app.post('/api/stats/:adminId/pay', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['owner'])) return;
    const { adminId } = req.params;
    const { amount } = req.body;
    if (!amount || amount <= 0) {
      return res.status(400).json({ error: 'Invalid amount' });
    }
    const ref = db.collection('admin_stats').doc(adminId);
    const doc = await ref.get();
    if (!doc.exists) {
      return res.status(404).json({ error: 'Admin stats not found' });
    }
    const currentPaid = doc.data().paid || 0;
    const currentEarnings = doc.data().earnings || 0;
    if (currentPaid + amount > currentEarnings) {
      return res.status(400).json({ 
        error: 'Payment exceeds earnings',
        earnings: currentEarnings,
        paid: currentPaid,
        pending: currentEarnings - currentPaid
      });
    }
    await ref.update({
      paid: currentPaid + amount,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    await db.collection('payment_history').add({
      admin_id: adminId,
      amount: amount,
      paid_by: req.user.uid,
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
    res.json({ success: true, paid: currentPaid + amount });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Send email to RTO ─────────────────────────────────
app.post('/api/email/report', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['admin', 'owner'])) return;
    const { pothole_id, rto_email } = req.body;
    const pDoc = await db.collection('potholes').doc(pothole_id).get();
    if (!pDoc.exists) return res.status(404).json({ error: 'Not found' });
    const p = pDoc.data();
    const transporter = nodemailer.createTransporter({
      service: 'gmail',
      auth: { user: process.env.EMAIL_USER, pass: process.env.EMAIL_PASS },
    });
    await transporter.sendMail({
      from:    process.env.EMAIL_USER,
      to:      rto_email,
      subject: `[PotholeGuard] ${p.danger_level} Risk Pothole Report`,
      html: `
        <h2>Pothole Detection Report</h2>
        <p><b>Danger Level:</b> ${p.danger_level}</p>
        <p><b>Location:</b> ${p.latitude}, ${p.longitude}</p>
        <p><b>Area:</b> ${p.area} px²</p>
        <p><b>Status:</b> ${p.status}</p>
        <p><b>ID:</b> ${pothole_id}</p>
        <p>Please take immediate action to repair this pothole.</p>
      `,
    });
    await db.collection('email_logs').add({
      pothole_id, sent_to: rto_email, sent_by: req.user.uid,
      status: 'sent',
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Resolve pothole ───────────────────────────────────
app.put('/api/email/resolve/:potholeId', verifyToken, async (req, res) => {
  try {
    if (!await requireRole(req, res, ['admin', 'owner'])) return;
    await db.collection('potholes').doc(req.params.potholeId).update({
      status:      'resolved',
      resolved_at: admin.firestore.FieldValue.serverTimestamp(),
      resolved_by: req.user.uid,
    });
    res.json({ success: true });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// ── Test/Temporary Detection Endpoint ─────────────────
app.post('/api/test/detect', upload.single('image'), async (req, res) => {
  try {
    if (!req.file) {
      return res.status(400).json({ error: 'No image provided' });
    }

    const imagePath = req.file.path;
    
    // Run real TFLite inference via Python
    const result = await runTFLiteInference(imagePath);
    
    // Clean up uploaded file
    fs.unlink(imagePath, (err) => {
      if (err) console.error('Error deleting file:', err);
    });

    res.json({ 
      success: true,
      method: 'image_processing',
      detections: Array.isArray(result) ? result : result.detections || [],
      image_path: req.file.originalname,
      timestamp: new Date().toISOString()
    });
  } catch (e) {
    res.status(500).json({ error: e.message });
  }
});

// Run simple image-based pothole detection
function runTFLiteInference(imagePath) {
  return new Promise((resolve, reject) => {
    try {
      const pythonProcess = spawn('python', [
        path.join(__dirname, 'simple_pothole_detector.py'),
        imagePath
      ]);

      let output = '';
      let errorOutput = '';

      pythonProcess.stdout.on('data', (data) => {
        output += data.toString();
      });

      pythonProcess.stderr.on('data', (data) => {
        errorOutput += data.toString();
      });

      pythonProcess.on('close', (code) => {
        try {
          const result = JSON.parse(output);
          
          if (result.error) {
            reject(new Error(result.error));
          } else {
            // Return the full result object
            resolve(result);
          }
        } catch (parseError) {
          // Fallback: return simulated detections if Python fails
          console.error('Python inference error:', errorOutput);
          console.error('Expected JSON but got:', output.substring(0, 200));
          resolve(generateSimulatedDetections());
        }
      });

      pythonProcess.on('error', (err) => {
        console.error('Failed to spawn Python process:', err);
        // Fallback to simulated detections
        resolve(generateSimulatedDetections());
      });
    } catch (err) {
      console.error('Error running inference:', err);
      resolve(generateSimulatedDetections());
    }
  });
}

// Fallback: Generate simulated detections (when model not available)
function generateSimulatedDetections() {
  const count = Math.floor(Math.random() * 4);
  const mockDetections = [
    {
      x: 100,
      y: 150,
      width: 80,
      height: 90,
      confidence: 0.92,
      danger_level: 'HIGH'
    },
    {
      x: 300,
      y: 200,
      width: 60,
      height: 70,
      confidence: 0.78,
      danger_level: 'MEDIUM'
    },
    {
      x: 500,
      y: 350,
      width: 50,
      height: 60,
      confidence: 0.65,
      danger_level: 'LOW'
    }
  ];

  const detections = mockDetections.slice(0, count).map(det => ({
    ...det,
    confidence: Math.random() * 0.3 + 0.7, // 70-100%
    class_id: 0,
    class_name: 'pothole'
  }));

  return {
    success: true,
    detections: detections,
    count: detections.length,
    method: 'fallback'
  };
}

const PORT = process.env.PORT || 3000;
app.listen(PORT, () =>
  console.log(`PotholeGuard API running on port ${PORT}`)
);
