# Sri Siva Sai Seeds — Farmer Flutter Android App
# FastAPI Backend Specification & Integration Contract
**Target Application:** Sri Siva Sai Seeds (`com.srisivasai.seeds`) — Android Farmer Application  
**Backend Architect:** For Ajay (FastAPI / PostgreSQL / Storage Backend Developer)  
**Specification Version:** 1.0.0 (Production Migration)  
**Date:** September 21, 2026  

---

## 1. Executive Architecture

The current Sri Siva Sai Seeds Farmer Android application was migrated from an approved Capacitor/React mobile application into a production-grade Flutter application. Currently, the Flutter client connects directly to a cloud Supabase instance utilizing the Supabase Dart SDK (`supabase_flutter`), Supabase Auth, PostgreSQL Row Level Security (RLS), Supabase Storage buckets, and custom RPC functions (`purchase_seeds`, `create_booking_slot`).

```
CURRENT ARCHITECTURE:
Flutter Farmer Android App (Dart)
       │
       ├── Supabase Auth (GoTrue REST / Phone-to-email fallback)
       ├── Supabase PostgREST Client (Direct table queries & joins)
       ├── Supabase RPC (purchase_seeds, create_booking_slot)
       ├── Supabase Storage (Public & private buckets)
       └── Supabase Edge Functions (auth-api)
               │
               ▼
       PostgreSQL Database (Supabase Managed)
```

To achieve complete data sovereignty, customized business workflow orchestration, enterprise security, and independent scalability, this specification defines the exact contract for a **FastAPI backend** that will replace Supabase entirely.

```
TARGET ARCHITECTURE:
Flutter Farmer Android App (Dart)
       │
       ▼ (HTTPS / TLS 1.3 / JSON REST + Multipart Upload)
FastAPI Backend (Python 3.11+ / Uvicorn / Pydantic v2)
       │
       ├── Authentication & JWT Middleware (Bearer token)
       ├── Farmer Context & Ownership Guards (Zero IDOR)
       ├── Business Logic & Transaction Locks (FOR UPDATE)
       ├── S3-Compatible / Local Storage Engine
       └── Firebase Cloud Messaging (FCM Admin SDK)
               │
               ▼ (Asyncpg / SQLAlchemy Core pool)
PostgreSQL 16+ Database (Production Relational Schema)
```

### Architectural Mandate
1. **Zero UI Redesign**: The Flutter Farmer UI layout, components, screens, dialogs, forms, typography, and UX workflows must NOT change when transitioning from Supabase to FastAPI.
2. **Deterministic Identity Chain**: A logged-in farmer's identity must be inferred strictly and securely from the cryptographic `access_token` on the FastAPI server. A farmer client cannot spoof or override `farmer_id` in request payloads.
3. **Atomic Concurrency**: High-contention operations (Seed stock decrements and Warehouse Slot booking capacity) must use database row-level locking (`SELECT ... FOR UPDATE`) inside transactions to prevent double-booking and overselling.

---

## 2. Complete Farmer Module Inventory

The audit of the entire Flutter Farmer codebase (`lib/`) and the approved golden-source Capacitor app reveals 36 functional sub-domains:

| # | Module / Feature | Flutter Implementation Path | Backend Requirement Status |
|---|---|---|---|
| 1 | **Authentication (Login)** | `lib/features/auth/presentation/login_screen.dart` | REQUIRED: Mobile/Password Auth + Token Generation |
| 2 | **Credential Manager Integration** | `lib/platform/credentials/credential_manager_service.dart` | REQUIRED: Standard Form/Bearer Token Compatibility |
| 3 | **Session / Token Lifecycle** | `lib/features/auth/presentation/splash_screen.dart` | REQUIRED: Token Verification, Refresh, Auto-login |
| 4 | **Language / Localization** | `lib/core/localization/app_localizations.dart` | CLIENT-SIDE: English, Telugu, Hindi (No API needed) |
| 5 | **Onboarding Tour** | `lib/features/auth/presentation/onboarding_screen.dart` | CLIENT-SIDE: Cached locally in `SharedPreferences` |
| 6 | **Farmer Profile** | `lib/data/repositories/farmer_repository.dart` | REQUIRED: Read profile (`farmer_profiles` + `users`) |
| 7 | **Home Dashboard** | `lib/features/home/presentation/home_screen.dart` | REQUIRED: Aggregated dashboard KPI endpoint |
| 8 | **Weather Advisory** | `lib/features/home/presentation/home_screen.dart` | REQUIRED: Weather API endpoint (proxy/cached) |
| 9 | **Your Fields (Crops list)** | `lib/features/home/presentation/home_screen.dart` | REQUIRED: Read active crops for dashboard rings |
| 10 | **Today's Mandi Prices** | `lib/features/home/presentation/home_screen.dart` | REQUIRED: Read latest market rates |
| 11 | **Recent Orders & Bookings** | `lib/features/home/presentation/home_screen.dart` | REQUIRED: Combined recent purchase & slot list |
| 12 | **Crops List & Details** | `lib/features/crops/presentation/crops_screen.dart` | REQUIRED: CRUD on `crops` |
| 13 | **Crop Registration (Add Field)**| `lib/features/crops/presentation/crops_screen.dart` | REQUIRED: Insert crop + auto-generate farm visits |
| 14 | **Crop Cycle Update (Edit)** | `lib/features/crops/presentation/crops_screen.dart` | REQUIRED: Update crop stage/acres/dates |
| 15 | **Crop Deletion** | `lib/features/crops/presentation/crops_screen.dart` | REQUIRED: Delete crop & associated inspection visits |
| 16 | **Crop Scanner (Camera/Gallery)**| `lib/features/crops/presentation/crops_screen.dart` | REQUIRED: Multipart upload scan image + insert visit |
| 17 | **Farm Visits / Inspections** | `lib/features/crops/presentation/crops_screen.dart` | REQUIRED: Read visits for crop ID |
| 18 | **Seed Catalog** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: Read active seeds inventory |
| 19 | **Seed Search & Crop Chips** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: Query filtering by crop type and name |
| 20 | **Seed Filters (Modal)** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: Min/Max price, crop, warehouse, in-stock |
| 21 | **Seed Product Images** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: Static / CDN image streaming from storage |
| 22 | **Seed Purchase Submission** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: Atomic purchase, stock hold, invoice creation |
| 23 | **Seed Purchase Invoice** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: Order invoice payload generation |
| 24 | **Seed Purchase History** | `lib/features/seeds/presentation/seed_catalog_screen.dart` | REQUIRED: List purchases with seed joined details |
| 25 | **Warehouses Directory** | `lib/features/grain_sales/presentation/grain_sales_screen.dart` | REQUIRED: Read warehouses list |
| 26 | **Warehouse Delivery Booking** | `lib/features/grain_sales/presentation/grain_sales_screen.dart` | REQUIRED: Atomic slot reservation with capacity locking |
| 27 | **Grain Booking Cancellation** | `lib/features/grain_sales/presentation/grain_sales_screen.dart` | REQUIRED: Cancel booking slot & release capacity |
| 28 | **Grain Sales History** | `lib/features/grain_sales/presentation/grain_sales_screen.dart` | REQUIRED: Read grain sale procurement records |
| 29 | **Notifications List & Badge** | `lib/features/home/presentation/main_layout_screen.dart` | REQUIRED: Read user notifications + unread count |
| 30 | **Notification Read & Mark All** | `lib/features/home/presentation/main_layout_screen.dart` | REQUIRED: Update notification read state |
| 31 | **Personal Information Edit** | `lib/features/account/presentation/account_screen.dart` | REQUIRED: Update name, email, address in profile |
| 32 | **Agricultural Details Edit** | `lib/features/account/presentation/account_screen.dart` | REQUIRED: Update acres, soil, irrigation, crop types |
| 33 | **Bank Details & Change Request**| `lib/features/account/presentation/account_screen.dart` | REQUIRED: Insert into `bank_change_requests` |
| 34 | **KYC Document Uploads** | `lib/features/account/presentation/account_screen.dart` | REQUIRED: Multipart upload Aadhaar/Passbook/Land/Avatar |
| 35 | **Financial Ledger Transactions**| `lib/features/account/presentation/account_screen.dart` | REQUIRED: Read transaction ledger |
| 36 | **Transaction Statement PDF** | `lib/features/account/presentation/widgets/pdf_generator.dart`| CLIENT-SIDE: Generates PDF from transaction JSON |

---

## 3. Flutter → Backend Dependency Map

```
┌──────────────────────────────────────────────┐
│       Flutter Client Service Layer           │
│   (FarmerRepository in farmer_repository.dart)│
└──────────────────────┬───────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────┐
│           FastAPI Router Layer               │
│               (/api/v1/farmer)               │
├──────────────────────┬───────────────────────┤
│ Auth Router          │ /auth/*               │
│ Profile Router       │ /profile/*            │
│ Dashboard Router     │ /dashboard/*          │
│ Seeds Router         │ /seeds/*              │
│ Crops Router         │ /crops/*              │
│ Grain / Slots Router │ /grain-sales/*        │
│ Warehouses Router    │ /warehouses/*         │
│ Notifications Router │ /notifications/*      │
│ Transactions Router  │ /transactions/*       │
│ Documents Router     │ /documents/*          │
└──────────────────────┬───────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────┐
│          PostgreSQL 16+ Database             │
│  users, farmer_profiles, crops, farm_visits, │
│  seeds, seed_purchases, warehouses,          │
│  warehouse_slots, booking_slots, grain_sales,│
│  market_rates, bank_change_requests,         │
│  farmer_documents, transactions,             │
│  notifications                               │
└──────────────────────────────────────────────┘
```

---

## 4. API Endpoint Inventory

FastAPI base prefix: `/api/v1/farmer`

| Endpoint | Method | Purpose | Auth |
|---|---|---|---|
| `/auth/login` | POST | Authenticate mobile/password; return JWT tokens | Public |
| `/auth/refresh` | POST | Exchange refresh token for new access token | Public (Refresh Token) |
| `/auth/logout` | POST | Revoke session / tokens | Authenticated Farmer |
| `/profile` | GET | Retrieve authenticated farmer profile | Authenticated Farmer |
| `/profile` | PATCH | Update personal & agricultural profile fields | Authenticated Farmer |
| `/profile/bank-request` | POST | Submit formal bank account change request | Authenticated Farmer |
| `/dashboard` | GET | Aggregated KPI stats (crops, bookings, sales) | Authenticated Farmer |
| `/market-rates` | GET | Today's mandi rates by crop and grade | Authenticated / Public |
| `/seeds` | GET | Seed catalog with optional filters & search | Authenticated / Public |
| `/seeds/purchase` | POST | Place seed order (atomic stock hold + invoice) | Authenticated Farmer |
| `/seeds/purchases` | GET | Seed purchase history for authenticated farmer | Authenticated Farmer |
| `/crops` | GET | List crops registered by farmer | Authenticated Farmer |
| `/crops` | POST | Register new crop & generate visit inspections| Authenticated Farmer |
| `/crops/{crop_id}` | PATCH | Update crop stage, acreage, or notes | Authenticated Farmer |
| `/crops/{crop_id}` | DELETE | Delete crop and associated visit records | Authenticated Farmer |
| `/crops/{crop_id}/inspections`| GET | List field inspections for a specific crop | Authenticated Farmer |
| `/crops/{crop_id}/scan` | POST | Upload crop field scan image and submit review | Authenticated Farmer |
| `/crops/visits` | GET | All scheduled farm inspection visits | Authenticated Farmer |
| `/warehouses` | GET | Directory of warehouses with capacities | Authenticated / Public |
| `/warehouses/{warehouse_id}/slots`| GET | Available delivery slots for a warehouse & date| Authenticated Farmer |
| `/grain-sales/book-slot` | POST | Reserve delivery slot (atomic FOR UPDATE lock)| Authenticated Farmer |
| `/grain-sales/bookings` | GET | List delivery bookings for farmer | Authenticated Farmer |
| `/grain-sales/bookings/{slot_id}`| DELETE | Cancel a booked delivery slot | Authenticated Farmer |
| `/grain-sales/offers` | GET | List grain sale offers submitted | Authenticated Farmer |
| `/grain-sales/offers` | POST | Submit new grain sale procurement offer | Authenticated Farmer |
| `/notifications` | GET | Fetch notifications for farmer | Authenticated Farmer |
| `/notifications/unread-count` | GET | Lightweight unread notifications count | Authenticated Farmer |
| `/notifications/{id}/read` | PATCH | Mark specific notification as read | Authenticated Farmer |
| `/notifications/read-all` | POST | Mark all notifications as read | Authenticated Farmer |
| `/notifications/fcm-token` | POST | Register device FCM token for push notifications| Authenticated Farmer |
| `/transactions` | GET | Farmer financial ledger transactions | Authenticated Farmer |
| `/documents/upload` | POST | Multipart upload KYC document (Aadhaar/Bank/etc)| Authenticated Farmer |

---

## 5. Authentication Contract

### Identity Chain in Database
* **Legacy Supabase**: `auth.users.id` (UUID) ──[profiles.app_user_id]──► `users.id` (bigint integer) ──► `farmer_profiles.user_id` (bigint integer).
* **Target FastAPI Architecture**:
  * Unified user table `users` with primary key `id` (`BIGINT`).
  * `farmer_profiles` has foreign key `user_id REFERENCES users(id) ON DELETE CASCADE`.
  * The JWT contains:
    * `sub`: stringified integer ID of `users.id` (e.g. `"14"`).
    * `farmer_id`: integer ID of `users.id` (e.g. `14`).
    * `role`: `"farmer"`.
    * `phone`: `"9502662924"`.
    * `exp`: Unix expiration timestamp (15 minutes for access, 30 days for refresh).

### POST `/api/v1/farmer/auth/login`
**Purpose:** Authenticate farmer using 10-digit mobile number and password. Supports credential managers.

**Request Headers:**
```http
Content-Type: application/json
Accept: application/json
```

**Request Body JSON:**
```json
{
  "phone": "9502662924",
  "password": "FarmerPassword123"
}
```

**Validation Rules:**
* `phone`: Required, string, digits only (10 to 12 digits, strip leading `+91` or `0`).
* `password`: Required, string, min length 6.

**Response JSON (200 OK):**
```json
{
  "success": true,
  "access_token": "eyJhbGciOiJIUzI1NiIsIn...",
  "refresh_token": "def502003c9d747b...",
  "token_type": "bearer",
  "expires_in": 900,
  "user": {
    "id": 14,
    "name": "Asha",
    "phone": "9502662924",
    "email": "asha@srisivasaiseeds.com",
    "role": "farmer",
    "status": "active"
  },
  "farmer_profile": {
    "farmer_id": 14,
    "farm_name": "Kaveri Farm",
    "village": "Kalluru",
    "district": "Kurnool",
    "state": "Andhra Pradesh",
    "acres_of_land": 12.0,
    "avatar_url": "https://storage.srisivasaiseeds.com/avatars/farmer_14.jpg"
  }
}
```

**Error Codes:**
* `400 Bad Request`: Validation error.
* `401 Unauthorized`: Invalid credentials.
* `403 Forbidden`: Account deactivated or pending approval.

---

## 6. Database Schema Requirements

Ajay must ensure the PostgreSQL database contains the following exact tables and constraints:

### 1. `users`
* `id`: `BIGSERIAL PRIMARY KEY`
* `phone`: `VARCHAR(15) UNIQUE NOT NULL` (indexed)
* `password_hash`: `VARCHAR(255) NOT NULL` (Argon2id or bcrypt)
* `name`: `VARCHAR(100) NOT NULL`
* `email`: `VARCHAR(100) NULL`
* `role`: `VARCHAR(20) NOT NULL DEFAULT 'farmer'` (CHECK: `farmer`, `manager`, `super_admin`)
* `status`: `VARCHAR(20) NOT NULL DEFAULT 'active'` (CHECK: `active`, `pending`, `deactivated`)
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`
* `updated_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 2. `farmer_profiles`
* `id`: `BIGSERIAL PRIMARY KEY`
* `user_id`: `BIGINT UNIQUE NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `farm_name`: `VARCHAR(100) DEFAULT 'My Farm'`
* `village`: `VARCHAR(100)`
* `district`: `VARCHAR(100) DEFAULT 'Kurnool'`
* `state`: `VARCHAR(100) DEFAULT 'Andhra Pradesh'`
* `acres_of_land`: `NUMERIC(8,2) DEFAULT 0.0`
* `soil_type`: `VARCHAR(100) DEFAULT 'Black Cotton Soil'`
* `irrigation_type`: `VARCHAR(100) DEFAULT 'Drip Irrigation'`
* `primary_crop`: `VARCHAR(100)`
* `secondary_crop`: `VARCHAR(100)`
* `bank_name`: `VARCHAR(100)`
* `bank_account_number`: `VARCHAR(50)`
* `bank_ifsc`: `VARCHAR(20)`
* `upi_id`: `VARCHAR(50)`
* `avatar_url`: `TEXT`
* `aadhaar_url`: `TEXT`
* `passbook_url`: `TEXT`
* `land_proof_url`: `TEXT`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`
* `updated_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 3. `seeds`
* `id`: `BIGSERIAL PRIMARY KEY`
* `name`: `VARCHAR(150) NOT NULL`
* `crop_type`: `VARCHAR(50) NOT NULL` (e.g. Cotton, Rice, Maize, Groundnut, Wheat, Pulses)
* `variety`: `VARCHAR(100)`
* `price_per_kg`: `NUMERIC(10,2) NOT NULL`
* `old_price`: `NUMERIC(10,2)`
* `stock_kg`: `NUMERIC(12,2) NOT NULL DEFAULT 0`
* `on_hold_kg`: `NUMERIC(12,2) NOT NULL DEFAULT 0`
* `image_url`: `TEXT`
* `warehouse_id`: `BIGINT REFERENCES warehouses(id) ON DELETE SET NULL`
* `is_active`: `BOOLEAN DEFAULT TRUE`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`
* `updated_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 4. `seed_purchases`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT` (indexed)
* `seed_id`: `BIGINT NOT NULL REFERENCES seeds(id) ON DELETE RESTRICT` (indexed)
* `quantity_kg`: `NUMERIC(10,2) NOT NULL`
* `price_per_kg`: `NUMERIC(10,2) NOT NULL`
* `total_amount`: `NUMERIC(12,2) NOT NULL`
* `grade`: `VARCHAR(10) DEFAULT 'A'`
* `payment_status`: `VARCHAR(20) DEFAULT 'pending'` (CHECK: `pending`, `paid`, `failed`)
* `invoice_number`: `VARCHAR(50) UNIQUE NOT NULL`
* `pickup_date`: `DATE`
* `warehouse_id`: `BIGINT REFERENCES warehouses(id)`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 5. `crops`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `crop_name`: `VARCHAR(100)`
* `crop_type`: `VARCHAR(50) NOT NULL`
* `acres`: `NUMERIC(8,2) NOT NULL`
* `sowing_date`: `DATE NOT NULL`
* `harvest_date`: `DATE`
* `status`: `VARCHAR(30) DEFAULT 'Sowing'` (CHECK: `Sowing`, `Growing`, `Maturity`, `Harvest`)
* `notes`: `TEXT`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`
* `updated_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 6. `farm_visits` (Inspections & Scans)
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `crop_id`: `BIGINT NOT NULL REFERENCES crops(id) ON DELETE CASCADE` (indexed)
* `visit_month`: `INTEGER DEFAULT 1`
* `visit_date`: `DATE NOT NULL`
* `status`: `VARCHAR(30) DEFAULT 'scheduled'` (CHECK: `scheduled`, `completed`, `pending_review`)
* `notes`: `TEXT`
* `image_url`: `TEXT`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 7. `warehouses`
* `id`: `BIGSERIAL PRIMARY KEY`
* `name`: `VARCHAR(150) NOT NULL`
* `address`: `TEXT`
* `location`: `VARCHAR(100)`
* `capacity`: `NUMERIC(12,2) DEFAULT 100000.0`
* `available_capacity`: `NUMERIC(12,2) DEFAULT 100000.0`
* `contact_number`: `VARCHAR(20)`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 8. `warehouse_slots`
* `id`: `BIGSERIAL PRIMARY KEY`
* `warehouse_id`: `BIGINT NOT NULL REFERENCES warehouses(id) ON DELETE CASCADE` (indexed)
* `slot_date`: `DATE NOT NULL`
* `slot_time`: `VARCHAR(50) NOT NULL` (e.g. `09:00 AM - 12:00 PM`)
* `total_capacity_kg`: `NUMERIC(12,2) DEFAULT 50000.0`
* `booked_capacity_kg`: `NUMERIC(12,2) DEFAULT 0.0`
* `max_bookings`: `INTEGER DEFAULT 10`
* `current_booking_count`: `INTEGER DEFAULT 0`
* `status`: `VARCHAR(20) DEFAULT 'active'`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 9. `booking_slots`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT` (indexed)
* `warehouse_id`: `BIGINT NOT NULL REFERENCES warehouses(id) ON DELETE RESTRICT`
* `warehouse_slot_id`: `BIGINT REFERENCES warehouse_slots(id) ON DELETE SET NULL`
* `grain_type`: `VARCHAR(50) NOT NULL`
* `quantity_kg`: `NUMERIC(10,2) NOT NULL`
* `booking_date`: `DATE NOT NULL`
* `delivery_address`: `TEXT`
* `status`: `VARCHAR(30) DEFAULT 'pending'` (CHECK: `pending`, `confirmed`, `cancelled`, `rejected`)
* `procurement_status`: `VARCHAR(30) DEFAULT 'pending_procurement'`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 10. `grain_sales`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT` (indexed)
* `crop_type`: `VARCHAR(50) NOT NULL`
* `grade`: `VARCHAR(10) DEFAULT 'A'`
* `quantity_kg`: `NUMERIC(10,2) NOT NULL`
* `price_per_kg`: `NUMERIC(10,2) NOT NULL`
* `status`: `VARCHAR(30) DEFAULT 'pending'` (CHECK: `pending`, `approved`, `completed`, `rejected`)
* `notes`: `TEXT`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 11. `market_rates`
* `id`: `BIGSERIAL PRIMARY KEY`
* `crop_type`: `VARCHAR(50) NOT NULL`
* `grade`: `VARCHAR(10) NOT NULL`
* `variety`: `VARCHAR(100)`
* `price_per_kg`: `NUMERIC(10,2) NOT NULL`
* `change_percentage`: `NUMERIC(5,2) DEFAULT 0.0`
* `effective_date`: `DATE NOT NULL DEFAULT CURRENT_DATE`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 12. `bank_change_requests`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `bank_name`: `VARCHAR(100) NOT NULL`
* `account_number`: `VARCHAR(50) NOT NULL`
* `ifsc_code`: `VARCHAR(20) NOT NULL`
* `status`: `VARCHAR(20) DEFAULT 'pending'` (CHECK: `pending`, `approved`, `rejected`)
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 13. `farmer_documents`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `document_type`: `VARCHAR(30) NOT NULL` (CHECK: `avatar`, `aadhaar`, `passbook`, `land`)
* `file_url`: `TEXT NOT NULL`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 14. `transactions`
* `id`: `BIGSERIAL PRIMARY KEY`
* `farmer_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `reference_type`: `VARCHAR(50) NOT NULL` (CHECK: `seed_purchase`, `grain_sale`, `procurement`)
* `reference_id`: `BIGINT`
* `amount`: `NUMERIC(12,2) NOT NULL`
* `upi_id`: `VARCHAR(50)`
* `transaction_id`: `VARCHAR(100)`
* `direction`: `VARCHAR(10) NOT NULL` (CHECK: `credit`, `debit`)
* `status`: `VARCHAR(20) DEFAULT 'completed'` (CHECK: `pending`, `completed`, `failed`)
* `description`: `TEXT NOT NULL`
* `invoice_number`: `VARCHAR(50)`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 15. `notifications`
* `id`: `BIGSERIAL PRIMARY KEY`
* `user_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `title`: `VARCHAR(150) NOT NULL`
* `message`: `TEXT NOT NULL`
* `type`: `VARCHAR(30) DEFAULT 'info'` (CHECK: `info`, `warning`, `success`, `alert`)
* `reference_type`: `VARCHAR(50)`
* `reference_id`: `BIGINT`
* `is_read`: `BOOLEAN DEFAULT FALSE`
* `created_at`: `TIMESTAMPTZ DEFAULT NOW()`

### 16. `fcm_device_tokens` (NEW for FastAPI Push Notifications)
* `id`: `BIGSERIAL PRIMARY KEY`
* `user_id`: `BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE` (indexed)
* `fcm_token`: `TEXT UNIQUE NOT NULL`
* `device_type`: `VARCHAR(20) DEFAULT 'android'`
* `updated_at`: `TIMESTAMPTZ DEFAULT NOW()`

---

## 7. Storage Requirements & Object Storage Architecture

Ajay must provide an S3-compatible or static web storage endpoint that serves media files over HTTPS.

| Bucket / Prefix | Purpose | Read Policy | Write Policy | Allowed MIME | Max Size |
|---|---|---|---|---|---|
| `seeds/` | Seed product catalog imagery | Public Read | Admin/FastAPI only | `image/jpeg`, `image/png`, `image/webp` | 5 MB |
| `avatars/` | Farmer profile avatar images | Public Read | Authenticated Farmer (Own ID only) | `image/jpeg`, `image/png` | 2 MB |
| `documents/` | Aadhaar, Passbook, Land Proof | Restricted Read (Pre-signed URL) | Authenticated Farmer (Own ID only) | `image/jpeg`, `image/png`, `application/pdf` | 5 MB |
| `crop_scans/` | Field inspection scanner photos | Authenticated Read | Authenticated Farmer (Own ID only) | `image/jpeg`, `image/png` | 5 MB |

**Public URL Resolution Pattern:**
`https://storage.srisivasaiseeds.com/uploads/seeds/{filename}`

---

## 8. Seed API Contract

### GET `/api/v1/farmer/seeds`
**Query Parameters:**
* `q` (string, optional): search seed name or variety.
* `crop_type` (string, optional): category filter (`All`, `Cotton`, `Rice`, `Wheat`, `Maize`, `Groundnut`, `Pulses`).
* `min_price` (float, optional): minimum price per kg.
* `max_price` (float, optional): maximum price per kg.
* `warehouse_id` (int, optional): warehouse filter.
* `in_stock_only` (bool, optional, default false): filter `stock_kg > 0`.

**Response JSON (200 OK):**
```json
[
  {
    "id": 1,
    "name": "TDN-58 Groundnut",
    "crop_type": "Groundnut",
    "variety": "High Oil",
    "price_per_kg": 85.0,
    "old_price": 98.0,
    "stock_kg": 4500.0,
    "image_url": "https://storage.srisivasaiseeds.com/uploads/seeds/groundnut_tdn58.png",
    "warehouse_id": 1
  }
]
```

### POST `/api/v1/farmer/seeds/purchase`
**Purpose:** Replaces `purchase_seeds` RPC. Executes inside an isolated database transaction with row-level locks on `seeds`.

**Request Body:**
```json
{
  "seed_id": 1,
  "quantity_kg": 5.0,
  "grade": "A",
  "warehouse_id": 1,
  "pickup_date": "2026-09-22",
  "payment_method": "warehouse"
}
```

**FastAPI Transaction Execution:**
1. `SELECT * FROM seeds WHERE id = :seed_id FOR UPDATE;`
2. Validate `seed.is_active == True` and `seed.stock_kg >= quantity_kg`.
3. Compute total: `total_amount = seed.price_per_kg * quantity_kg`.
4. Generate invoice number: `INV-{timestamp}`.
5. Insert into `seed_purchases` (`payment_status = 'pending'`).
6. Update `seeds`: `stock_kg = stock_kg - quantity_kg`, `on_hold_kg = on_hold_kg + quantity_kg`.
7. Insert farmer notification into `notifications`.
8. Trigger FCM push notification to farmer: `"Seed Order Placed — Your order is pending pickup at Kurnool Central Warehouse Hub"`.
9. Commit transaction.

**Response JSON (201 Created):**
```json
{
  "success": true,
  "order_id": "ORD-1042",
  "invoice_number": "INV-1789854200",
  "seed_name": "TDN-58 Groundnut",
  "quantity_kg": 5.0,
  "grade": "A",
  "warehouse_name": "Kurnool Central Warehouse Hub",
  "total_amount": 425.0,
  "payment_status": "Unpaid (Pay at Warehouse)",
  "message": "Order placed successfully!"
}
```

---

## 9. Crop API Contract

### GET `/api/v1/farmer/crops`
**Response JSON (200 OK):**
```json
[
  {
    "id": 101,
    "farmer_id": 14,
    "crop_name": "North Paddy",
    "crop_type": "Rice",
    "acres": 4.2,
    "sowing_date": "2026-06-15",
    "harvest_date": "2026-11-20",
    "status": "Growing",
    "notes": "Field Plot A"
  }
]
```

### POST `/api/v1/farmer/crops`
**Request Body:**
```json
{
  "crop_name": "Cotton Plot B",
  "crop_type": "Cotton",
  "acres": 6.8,
  "sowing_date": "2026-07-01",
  "harvest_date": "2026-12-15",
  "status": "Sowing",
  "location": "Near canal"
}
```
**Side Effect:** Automatically creates 2 scheduled inspection records in `farm_visits` at month 1 and month 4 (Cotton) or month 1 and month 3 (Others).

### POST `/api/v1/farmer/crops/{crop_id}/scan`
**Request:** `multipart/form-data`
* `image`: File (JPEG/PNG, max 5 MB).
* `notes`: String (optional).

**FastAPI Logic:**
1. Verifies that `crop_id` belongs to the authenticated farmer (`farmer_id == user.id`).
2. Saves image to `crop_scans/{farmer_id}_{crop_id}_{timestamp}.jpg`.
3. Inserts row into `farm_visits` with `status = 'pending_review'`, `image_url`, and `notes`.
4. Returns 201 Created with inspection details.

---

## 10. Grain Sales, Warehouses & Delivery Booking Contract

### Concurrency & Slot Locking (Crucial Requirement for Ajay)
To prevent overselling of warehouse slot capacity when multiple farmers book simultaneously, FastAPI must use PostgreSQL row-level locks.

**FastAPI Implementation Pattern:**
```python
@router.post("/grain-sales/book-slot", status_code=201)
async def book_delivery_slot(
    payload: BookingSlotRequest,
    current_farmer: Farmer = Depends(get_current_farmer),
    db: AsyncSession = Depends(get_db)
):
    async with db.begin():
        # 1. Lock the warehouse slot row exclusively
        stmt = (
            select(WarehouseSlot)
            .where(WarehouseSlot.id == payload.warehouse_slot_id, WarehouseSlot.status == "active")
            .with_for_update()
        )
        result = await db.execute(stmt)
        slot = result.scalar_one_or_none()
        
        if not slot:
            raise HTTPException(status_code=404, detail="Selected time slot not found or inactive")
            
        # 2. Check booking count
        if slot.current_booking_count >= slot.max_bookings:
            raise HTTPException(status_code=409, detail="Time slot booking capacity reached. Please select another slot.")
            
        # 3. Check weight capacity
        available_weight = slot.total_capacity_kg - slot.booked_capacity_kg
        if payload.quantity_kg > available_weight:
            raise HTTPException(status_code=409, detail=f"Weight limit exceeded. Available: {available_weight/100:.2f} Qtl")
            
        # 4. Prevent duplicate active booking by same farmer for same slot
        dup_stmt = select(BookingSlot).where(
            BookingSlot.farmer_id == current_farmer.id,
            BookingSlot.warehouse_slot_id == payload.warehouse_slot_id,
            BookingSlot.status.notin_(["cancelled", "rejected"])
        )
        if (await db.execute(dup_stmt)).first():
            raise HTTPException(status_code=409, detail="You already have an active booking for this time slot")
            
        # 5. Insert booking
        booking = BookingSlot(
            farmer_id=current_farmer.id,
            warehouse_id=payload.warehouse_id,
            warehouse_slot_id=payload.warehouse_slot_id,
            grain_type=payload.grain_type,
            quantity_kg=payload.quantity_kg,
            booking_date=payload.booking_date,
            delivery_address=payload.delivery_address,
            status="confirmed"
        )
        db.add(booking)
        
        # 6. Update slot capacity atomically
        slot.booked_capacity_kg += payload.quantity_kg
        slot.current_booking_count += 1
        
        # 7. Add notification
        notif = Notification(
            user_id=current_farmer.id,
            title="Booking Confirmed",
            message=f"Slot for {payload.quantity_kg/100:.2f} Qtl of {payload.grain_type} confirmed for {payload.booking_date}.",
            type="success"
        )
        db.add(notif)
        
    return {"success": True, "booking_id": booking.id, "message": "Slot booked successfully"}
```

---

## 11. Home Dashboard Contract

### GET `/api/v1/farmer/dashboard`
**Purpose:** Replaces multiple sequential frontend queries with a single, highly performant dashboard payload.

**Response JSON (200 OK):**
```json
{
  "farmer_id": 14,
  "farmer_name": "Asha",
  "farm_name": "Kaveri Farm",
  "active_crops_count": 2,
  "total_acres": 11.0,
  "pending_bookings": 1,
  "recent_earnings": 48300.0,
  "weather": {
    "temperature_c": 31,
    "feels_like_c": 34,
    "condition": "Clear",
    "advisory": "Good day to irrigate before noon",
    "humidity_percent": 58,
    "wind_kmh": 9
  },
  "crops": [
    {
      "id": 101,
      "crop_name": "North Paddy",
      "crop_type": "Rice",
      "acres": 4.2,
      "stage": "Growing",
      "stage_progress_percent": 87,
      "health_status": "Healthy"
    },
    {
      "id": 102,
      "crop_name": "Cotton Plot B",
      "crop_type": "Cotton",
      "acres": 6.8,
      "stage": "Growing",
      "stage_progress_percent": 47,
      "health_status": "Needs water"
    }
  ],
  "mandi_prices": [
    {
      "crop_type": "Paddy",
      "variety": "Common",
      "price_per_qtl": 2350.0,
      "change_percentage": 2.5
    },
    {
      "crop_type": "Maize",
      "variety": "Hybrid",
      "price_per_qtl": 2100.0,
      "change_percentage": -1.2
    },
    {
      "crop_type": "Cotton",
      "variety": "Medium Staple",
      "price_per_qtl": 7125.0,
      "change_percentage": 3.1
    }
  ],
  "recent_orders": [
    {
      "id": "ORD-12345",
      "type": "seed_purchase",
      "title": "Hybrid Paddy Seeds (27P37)",
      "date": "2025-07-12",
      "status": "Delivered",
      "amount": 2350.0
    },
    {
      "id": "GBK-56789",
      "type": "grain_booking",
      "title": "Grain Booking - Central Warehouse",
      "date": "2025-07-10",
      "status": "Confirmed",
      "amount": 0.0
    }
  ]
}
```

---

## 12. Account & KYC Documents Contract

### PATCH `/api/v1/farmer/profile`
**Allowed Updates:**
* Personal: `name`, `email`, `village`, `district`, `state`.
* Agricultural: `acres_of_land`, `soil_type`, `irrigation_type`, `primary_crop`, `secondary_crop`.
* **Security Guard:** `id`, `user_id`, `created_at`, `status`, and `role` must be stripped and rejected if submitted by client.

### POST `/api/v1/farmer/profile/bank-request`
**Request Body:**
```json
{
  "bank_name": "State Bank of India",
  "account_number": "10293847561",
  "ifsc_code": "SBIN0001234",
  "upi_id": "asha@sbi"
}
```
**Business Rule:** Creates a row in `bank_change_requests` with `status = 'pending'`. Does NOT immediately modify `farmer_profiles.bank_account_number` until an Admin or Manager reviews and approves it.

### POST `/api/v1/farmer/documents/upload`
**Request:** `multipart/form-data`
* `file`: Binary file.
* `doc_type`: String (`avatar`, `aadhaar`, `passbook`, `land`).

**FastAPI Logic:**
1. Validate file extension (`.jpg`, `.jpeg`, `.png`, `.pdf`) and MIME type.
2. Validate file size (max 5 MB).
3. Save to storage under `farmer_{farmer_id}/{doc_type}_{timestamp}.{ext}`.
4. Record into `farmer_documents` table.
5. Update specific column on `farmer_profiles` (`avatar_url`, `aadhaar_url`, `passbook_url`, or `land_proof_url`).
6. Return `{ "success": true, "url": "https://...", "doc_type": "..." }`.

---

## 13. Notifications & FCM Contract

### POST `/api/v1/farmer/notifications/fcm-token`
**Request Body:**
```json
{
  "fcm_token": "eK3...device_token...",
  "device_type": "android"
}
```
**FastAPI Logic:** Upserts into `fcm_device_tokens` for `user_id == current_farmer.id`.

### FCM Notification Dispatch Triggers:
1. **Seed Order Created**: Send push: *"Sri Siva Sai Seeds: Your seed order {order_id} has been placed. Pickup date: {date}"*.
2. **Delivery Slot Confirmed/Cancelled**: Send push: *"Warehouse Booking: Your booking for {date} has been {status}"*.
3. **Crop Inspection Completed**: Send push: *"Field Inspection: Officer review for {crop_name} is now available"*.
4. **Bank Request Reviewed**: Send push: *"Bank Details: Your bank update request has been {approved/rejected}"*.

---

## 14. Error Response Standard

Ajay must configure FastAPI's `HTTPException` and custom validation handlers to return this exact error schema:

```json
{
  "success": false,
  "error": {
    "code": "INSUFFICIENT_STOCK",
    "message": "Insufficient stock for TDN-58 Groundnut. Available: 4.5 Qtl",
    "details": null
  }
}
```

### Standard HTTP Status Codes:
* `200 OK`: Request successful.
* `201 Created`: Resource created.
* `400 Bad Request`: Payload validation failed.
* `401 Unauthorized`: Token missing, invalid, or expired.
* `403 Forbidden`: Accessing another farmer's resources (IDOR prevention).
* `404 Not Found`: Resource does not exist.
* `409 Conflict`: Concurrency conflict (out of stock, slot overbooked).
* `422 Unprocessable Entity`: Field validation error.
* `500 Internal Server Error`: Unhandled server exception.

---

## 15. Security & IDOR Prevention

1. **No Client Farmer ID**: In routes like `GET /crops`, `POST /crops`, `POST /seeds/purchase`, `POST /grain-sales/book-slot`, the client MUST NOT provide `farmer_id` in the request body or path. The backend derives `farmer_id = request.state.user.id`.
2. **Resource Ownership Verification**: On routes with path parameters (e.g. `PATCH /crops/{crop_id}` or `DELETE /grain-sales/bookings/{slot_id}`), FastAPI must query:
   ```python
   stmt = select(Crop).where(Crop.id == crop_id, Crop.farmer_id == current_farmer.id)
   ```
   If the resource exists but belongs to another farmer, return `403 Forbidden` or `404 Not Found`.
3. **Sensitive Bank Data**: `farmer_profiles.bank_account_number` must be masked in API responses (`******47561`). Only the last 4 digits are shown on frontend.
4. **Rate Limiting**: Enforce rate limiting of 60 requests/minute per farmer on standard endpoints, and 5 requests/minute on `/auth/login`.

---

## 16. Required Environment Variables for Ajay (FastAPI)

```env
# SERVER
ENVIRONMENT=production
HOST=0.0.0.0
PORT=8000
SECRET_KEY=generate_a_64_char_secure_random_key_here
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=15
REFRESH_TOKEN_EXPIRE_DAYS=30

# DATABASE
DATABASE_URL=postgresql+asyncpg://postgres:password@localhost:5432/srisivasai_db
DB_POOL_SIZE=20
DB_MAX_OVERFLOW=10

# STORAGE (Local or S3/MinIO)
STORAGE_DRIVER=s3
STORAGE_ENDPOINT_URL=https://s3.ap-south-1.amazonaws.com
STORAGE_BUCKET_NAME=srisivasai-production
STORAGE_ACCESS_KEY=AKIA...
STORAGE_SECRET_KEY=wJalr...
STORAGE_PUBLIC_URL=https://storage.srisivasaiseeds.com

# FIREBASE CLOUD MESSAGING
FIREBASE_CREDENTIALS_PATH=/etc/secrets/firebase_service_account.json

# CORS
ALLOWED_ORIGINS=["*"]
```

---

## 17. Flutter Integration Configuration (When FastAPI is Ready)

In Flutter (`lib/core/constants/app_constants.dart`):
```dart
class AppConstants {
  static const String apiBaseUrl = 'https://api.srisivasaiseeds.com/api/v1/farmer';
  static const String storageBaseUrl = 'https://storage.srisivasaiseeds.com';
}
```

A clean HTTP client (`Dio` or `http.Client`) with an `AuthInterceptor` will replace `SupabaseClientService`, providing:
1. Automatic Bearer token header injection (`Authorization: Bearer <token>`).
2. Automatic transparent token refresh on `401 Unauthorized` using `/auth/refresh`.
3. Offline request queueing / cache support.
