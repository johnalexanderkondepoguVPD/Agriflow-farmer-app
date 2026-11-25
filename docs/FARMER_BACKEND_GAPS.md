# Sri Siva Sai Seeds — Farmer Backend Gap Analysis & Migration Risks
**Target Application:** Sri Siva Sai Seeds (`com.srisivasai.seeds`) — Android Farmer Application  
**Audience:** Ajay (FastAPI Developer) & Mobile Engineering Team  
**Date:** September 21, 2026  

---

## 1. Executive Summary

This document details the exact technical gaps, inconsistencies, and risks discovered during the audit of the current Flutter Farmer application, the legacy React/Capacitor application, and the Supabase backend. It categorizes what is currently available, partially implemented, broken, or missing, and highlights what Ajay must address in the new FastAPI/PostgreSQL architecture.

---

## 2. Gap Classification Matrix

### A. Currently Available in Existing Supabase (Functional Baseline)
* **Seed Catalog Listing**: `seeds` table contains real active seeds with columns `name`, `crop_type`, `price_per_kg`, `stock_kg`, and `image_url`.
* **Seed Purchase Table**: `seed_purchases` table records orders, links to `farmer_id`, tracks quantities and amounts, and stores invoice numbers.
* **Crops Management**: `crops` table supports listing, insertion, updating, and deletion of farmer crops.
* **Farm Visits**: `farm_visits` table stores inspection records linked to `crop_id` and `farmer_id`.
* **Warehouses**: `warehouses` table lists warehouses with capacities and contact details.
* **Mandi Market Rates**: `market_rates` table stores commodity prices by grade and change percentages.
* **Bank Change Requests**: `bank_change_requests` table stores change requests submitted by farmers.
* **Transactions Ledger**: `transactions` table tracks debits and credits per farmer.

---

### B. Partially Available / Architecturally Fragile (Requires Re-architecture in FastAPI)

1. **Authentication & Identity Chain**:
   * *The Problem*: Supabase Auth creates an `auth.users` UUID. The database schema, however, uses an integer `BIGINT` (`users.id` / `app_user_id`) as the foreign key in `farmer_profiles`, `seed_purchases`, `crops`, `booking_slots`, `grain_sales`, and `transactions`.
   * *Current Band-aid*: Flutter has to query `profiles` table to look up `app_user_id`, or fallback to an Edge Function `auth-api (getUserData)`. If that lookup fails or returns null, Flutter falls back to an unauthenticated state or crashes queries.
   * *FastAPI Fix*: FastAPI must issue JWT tokens whose `sub` and `farmer_id` claim directly contain the canonical integer `users.id`. The frontend will never have to perform multi-step identity lookups again.

2. **Phone Number to Email Resolution**:
   * *The Problem*: Supabase Auth fundamentally requires an email address. When farmers log in with their 10-digit mobile number, the client has to call an Edge Function `resolvePhoneToEmail` or append `@agriseq.local` to fabricate a synthetic email address.
   * *FastAPI Fix*: Native mobile number authentication in FastAPI (`POST /api/v1/farmer/auth/login`) directly querying `users.phone`.

3. **Double Implementation of Purchases & Bookings**:
   * *The Problem*: Both `purchase_seeds` and `create_booking_slot` exist as stored procedures (RPCs) in PostgreSQL, but `farmer_repository.dart` has redundant fallback code that does direct table inserts if the RPC fails.
   * *FastAPI Fix*: The business logic belongs in FastAPI service layer with transactional integrity (`db.begin()` with `SELECT ... FOR UPDATE`), eliminating conflicting dual-path logic.

---

### C. Missing Backend Capabilities (Must be Built New in FastAPI)

1. **Push Notifications & FCM Device Token Management**:
   * *Current State*: Notifications are written to the database `notifications` table, but no real-time push notifications are dispatched to the Android device.
   * *Required*:
     * Table `fcm_device_tokens` (`user_id`, `fcm_token`, `device_type`, `updated_at`).
     * Endpoint `POST /api/v1/farmer/notifications/fcm-token`.
     * Background task / Firebase Admin SDK integration to dispatch push alerts when seed orders are placed, slot bookings are confirmed/cancelled, or inspection results are ready.

2. **Aggregated Dashboard Endpoint (`GET /api/v1/farmer/dashboard`)**:
   * *Current State*: The Flutter home screen currently fires 4 to 5 separate PostgREST queries in parallel (`getFarmerProfile`, `getCrops`, `getBookingSlots`, `getSeedPurchases`, `getMarketRates`, `grain_sales`), stitching together total acreage, pending counts, and recent earnings client-side.
   * *Required*: A single optimized FastAPI endpoint returning the entire dashboard payload in under 100ms.

3. **Warehouse Time Slot Availability (`GET /api/v1/farmer/warehouses/{id}/slots`)**:
   * *Current State*: The Capacitor app had a helper `getWarehouseSlots`, but Flutter currently books delivery directly without presenting the live hourly slots (`09:00 AM - 12:00 PM`, `01:00 PM - 04:00 PM`) and remaining weight capacity.
   * *Required*: An endpoint returning active slots for a warehouse on a selected date, showing remaining booking count and capacity in quintals.

4. **Weather Advisory Integration**:
   * *Current State*: Flutter displays weather data statically or simulated on the home advisory card.
   * *Required*: A lightweight server-side cached weather service (e.g. OpenWeatherMap API for Kurnool coordinates: `15.8281° N, 78.0373° E`), returning temperature, condition, humidity, and agronomy advisory.

---

### D. Broken in Current Code / Technical Debt

1. **Storage Bucket Redundancy & Confusion**:
   * *Current State*: Flutter code tries uploading to bucket `documents`, and if it fails, falls back to `farmer-documents`, or `avatars`. Storage paths and bucket names are inconsistent between `storageService.js` (`uploads/seeds/`, `Farm Visits/visits/`, `farmer documents/documents/`) and `farmer_repository.dart`.
   * *FastAPI Fix*: Standardize on clear storage directories:
     * Public seed images: `/uploads/seeds/{filename}`
     * Farmer avatars: `/uploads/avatars/{filename}`
     * KYC Documents: `/restricted/documents/farmer_{id}/{filename}`
     * Field scans: `/restricted/crop_scans/{filename}`

2. **Crop Scanner Result Ingestion**:
   * *Current State*: In `crops_screen.dart`, scanning a crop uploads an image to `documents` bucket and inserts a row into `farm_visits`. However, there is no automated AI/agronomist diagnostic response pipeline; the status remains indefinitely in `'scheduled'` or `'pending'`.
   * *FastAPI Requirement*: Support a status workflow (`pending_review` -> `reviewed`) with `diagnosis` and `recommendation` fields.

---

### E. Requires Database Migration / Schema Adjustments

1. **Add `on_hold_kg` to `seeds`**: Required to track reserved inventory for unpaid/pending seed orders before warehouse pickup.
2. **Add `booked_capacity_kg` & `current_booking_count` to `warehouse_slots`**: Required for atomic slot capacity checks.
3. **Add `fcm_device_tokens` Table**: Required for mobile push notifications.
4. **Add Indexes on Foreign Keys**:
   * `CREATE INDEX idx_seed_purchases_farmer_id ON seed_purchases(farmer_id);`
   * `CREATE INDEX idx_crops_farmer_id ON crops(farmer_id);`
   * `CREATE INDEX idx_booking_slots_farmer_id ON booking_slots(farmer_id);`
   * `CREATE INDEX idx_transactions_farmer_id ON transactions(farmer_id);`
   * `CREATE INDEX idx_notifications_user_id ON notifications(user_id);`

---

### F. Critical Blockers for Production Launch

1. **Concurrency Overselling**: Without `SELECT ... FOR UPDATE` row locks in FastAPI, two farmers buying the last available stock of a popular seed (e.g. `TDN-58 Groundnut`) will both succeed, leading to physical stockout at the warehouse.
2. **Insecure Storage Access (IDOR)**: Direct public access to confidential documents (`aadhaar_url`, `passbook_url`, `land_proof_url`) must be discontinued. Sensitive KYC files must be served only via pre-signed URLs or an authenticated streaming endpoint (`GET /api/v1/farmer/documents/{id}/file`).
3. **Password Security**: Supabase password hashes cannot be directly exported in plain text. During migration to FastAPI, either:
   * A password reset flow must be triggered for existing farmers via SMS OTP, or
   * A dual-auth fallback must be implemented during the migration window.
