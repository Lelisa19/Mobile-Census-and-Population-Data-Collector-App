# National Census Management System

A comprehensive system for digital census data collection, featuring a mobile app for enumerators and a real-time web portal for supervisors.

## 🏗 Project Architecture

- **Backend:** Node.js, Express, MongoDB (Port 5000)
- **Mobile App:** Flutter (Android/iOS)
- **Admin Portal:** Next.js, Tailwind CSS (Port 3000)

---

## 🚀 Getting Started

### 1. Backend (Node.js)
```bash
cd census_backend
npm install
npm start
```
- **Port:** `http://localhost:5000`
- **Health Check:** `http://localhost:5000/health`

### 2. Admin Portal (Next.js)
```bash
cd census_admin
npm install
npm run dev
```
- **URL:** `http://localhost:3000`
- **Credentials:**
  - **Email:** `admin@census.gov.et`
  - **Password:** `adminpassword`

### 3. Mobile App (Flutter)
```bash
# Ensure Flutter is installed and an emulator is running
flutter pub get
flutter run
```
- **API URL:** Defaults to `http://10.0.2.2:5000` (Android Emulator)
- **Credentials:**
  - **Email:** `enumerator@census.gov.et`
  - **Password:** `password123`

---

## 🛠 Key Features

### 📱 Mobile App (For Enumerators)
- **Bulletproof Offline Sync:** Work entirely offline; data is saved to a local encrypted SQLite DB.
- **Conflict Resolution:** Version-based syncing ensures data integrity.
- **Background Sync:** Automatically syncs data every 15 minutes via Flutter Workmanager.
- **Draft Support:** Automatically saves incomplete forms as drafts.

### 🌐 Admin Portal (For Supervisors)
- **Real-Time Dashboard:** Monitor national progress, active enumerators, and sync rates.
- **Enumerator Management:** Dynamically reassign districts and coverage areas.
- **System Alerts:** Instant notification if an enumerator has been inactive for >24 hours.
- **Performance Tracking:** Individual completion rates and last-seen statuses.

---

## 🔒 Security
- **Auth:** JWT-based authentication across all platforms.
- **RBAC:** Role-Based Access Control (Admin, Supervisor, Field Enumerator).
- **Encryption:** Mobile local database is encrypted (Phase 1).
