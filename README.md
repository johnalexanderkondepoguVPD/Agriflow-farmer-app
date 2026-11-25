# 🌾 Sri Siva Sai Seeds — Farmer Flutter App

A Flutter mobile application for the **Sri Siva Sai Seeds AgriFlow platform**, built for Indian farmers to manage crops, seeds, warehouse bookings, grain sales, and more.

---

## 📱 Download & Install APK

> **Latest release:** [`srisivasai-farmer-release.apk`](./srisivasai-farmer-release.apk)
> Built: September 29, 2026 | Size: ~43 MB | Version: 1.0.0

**To install:**
1. Download the APK file from this repo
2. Enable "Install from unknown sources" on your Android phone
3. Open the downloaded APK and install

---

## 🏗️ Architecture

```
lib/
  core/
    constants/     → App constants, API base URL config
    network/       → Dio API client (auto-attach JWT, refresh on 401)
    routing/       → GoRouter app navigation
    theme/         → App colors & theme
    services/      → Notifications, connectivity, invoice PDF
    localization/  → Multi-language (English + Telugu)
    widgets/       → Shared widgets
  data/
    repositories/  → Farmer API repository (all backend calls)
  features/
    auth/          → Login, Splash, Onboarding, Language selection
    home/          → Dashboard (crops, weather, mandi prices)
    crops/         → Crop management
    seeds/         → Seed catalog & purchase
    grain_sales/   → Grain offers & warehouse booking
    account/       → Farmer profile & documents
  platform/
    credentials/   → Secure credential storage
```

---

## 🔗 Backend

- **Live API:** `https://agriflow-backend-t8o4.onrender.com/api/v1/farmer`
- **API Docs:** `https://agriflow-backend-t8o4.onrender.com/api/v1/docs`
- **Backend Repo:** [Agri-Flow Backend](https://github.com/nagirikantiajay20-prog/Agri-Flow)

---

## 🚀 Getting Started (Dev Setup)

### Prerequisites
- Flutter SDK >= 3.0.0
- Android Studio / VS Code
- Android device or emulator (API 21+)

### Run the app
```bash
# Install dependencies
flutter pub get

# Run in debug mode (connects to live backend by default)
flutter run

# Build release APK
flutter build apk --release --dart-define=API_BASE_URL=https://agriflow-backend-t8o4.onrender.com/api/v1/farmer
```

---

## 🌐 Features

| Feature | Status |
|---------|--------|
| Login / Auth (phone + password) | ✅ |
| Dashboard (weather, crops, mandi prices) | ✅ |
| Crop Management (add, track, stages) | ✅ |
| Seed Catalog & Purchase | ✅ |
| Warehouse Booking | ✅ |
| Grain Sales / Offers | ✅ |
| Push Notifications (FCM) | ✅ |
| Telugu + English Localization | ✅ |
| Invoice PDF Download | ✅ |
| Farmer Profile & KYC Documents | ✅ |
| Offline connectivity handling | ✅ |

---

## 🔐 Test Credentials

```
Phone:    9999999999
Password: FarmerPassword123
```

---

## 📦 Handover Notes

- APK is included in this repo root for easy distribution
- Backend API is live on Render (free tier — monitored by UptimeRobot)
- Supabase DB is live and connected
- No `.env` file needed — API URL is baked in as default constant
