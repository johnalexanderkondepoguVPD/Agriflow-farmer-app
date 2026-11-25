# GLOBAL DATA INTEGRITY RULE — NON-NEGOTIABLE

## ZERO STATIC / HARDCODED / DUMMY / MOCK BUSINESS DATA

This application must NEVER use hardcoded, dummy, sample, placeholder, fake, simulated, seeded-for-UI, or screenshot-derived business data to make the UI look populated.

Screenshots, UIUX HTML, previous APK screens, and design references are ONLY visual/UX references. NEVER copy data values from them into the application.

Examples of data that MUST NOT be hardcoded:
- Farmer names
- Farmer IDs
- Phone numbers
- Farm names
- Field counts
- Acreage
- Crop names
- Crop cycles
- Crop status
- Seed products
- Seed prices
- Stock quantities
- Warehouses
- Warehouse addresses
- Warehouse capacity
- Mandi/market prices
- Grain quantities
- Grain sales
- Booking slots
- Orders
- Invoices
- Transaction amounts
- Bank details
- Documents
- Notifications
- Dashboard statistics
- Weather/business information when it is supposed to come from a service
- User permissions
- Roles
- Authentication/session information
- Any other business/domain data

## DYNAMIC DATA REQUIREMENT

Every business-data screen must be data-driven:
- Current backend: Supabase PostgreSQL + Supabase Edge Functions/RPCs.
- Future backend: FastAPI.
- UI widgets must depend on Repositories/Services, not direct static arrays.
- Loading -> real loading state
- Empty -> real empty state
- Backend error -> real error state
- Retry -> retry the real backend operation

## DYNAMIC CRUD REQUIREMENT
Data must be genuinely dynamic.
CRUD operations must modify backend data, reload from backend, and render the updated backend state.

## REFERENCE SCREENSHOT RULE
When reproducing a screenshot: COPY THE STRUCTURE, NOT THE DATA.
- The screenshot establishes typography, placement, dimensions, spacing, colors, component hierarchy, visual states.
- The backend establishes actual content, actual values, actual records, actual status, actual availability.

## AUTHENTICATION DATA
Authentication must always use real authentication.
No fake login success, no hardcoded user, no hardcoded token, no fake session.
Real Supabase authentication via `auth-api` edge function (`resolvePhoneToEmail`).
Autofill / Credential Manager assists user input only.
