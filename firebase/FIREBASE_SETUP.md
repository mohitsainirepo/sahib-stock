# Connecting Sahib Stock to Firebase (Android)

The app currently runs in **demo mode** (full UI, RBAC, separate Raw Material & Bulk modules, Inward/Outward, Tank Dip & Density calculators, Approvals, and Audit Trail) so you can run and test immediately on any Android phone or emulator.

## Step 1: Create a Firebase Project
1. Go to the Firebase Console and create a project (e.g., `sahib-stock-app`).
2. Enable **Authentication** → **Email/Password**.
3. Create **Cloud Firestore** (production mode, region `asia-south1` recommended for India).
4. Copy the rules from [`firebase/firestore.rules`](./firestore.rules) into **Firestore → Rules** and publish.

## Step 2: Add FlutterFire Dependencies
Add these packages to `pubspec.yaml`:
```yaml
dependencies:
  firebase_core: ^3.6.0
  firebase_auth: ^5.3.1
  cloud_firestore: ^5.4.4
  firebase_storage: ^12.3.4
  firebase_messaging: ^15.1.3
```

## Step 3: Configure Android App with FlutterFire CLI
Run from `/home/antigravity/sahib_stock`:
```bash
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android
```
This generates `lib/firebase_options.dart` and links `android/app/google-services.json`.

## Step 4: Collection Structure (Separate Raw Material & Bulk)
- `users/{uid}` — Role (`admin`, `manager`, `storekeeper`, `auditor`) & `assignedLocationIds[]`
- `locations/{locationId}` — Plants, godowns, tank farms
- `raw_materials/{itemId}` — Technical, Solvent, Emulsifier, Filler, Additive, Packaging
- `raw_material_movements/{id}` — Inward/Outward ledger (immutable)
- `bulk_items/{itemId}` — Tanks, IBC totes, drums, silos, density & dip charts
- `bulk_movements/{id}` — Bulk Inward/Outward ledger (immutable)
- `approvals/{id}` — Pending/Resolved variance adjustments (Manager/Admin approval required)
- `audit_logs/{id}` — Append-only tamper-proof change trail with `FieldValue.serverTimestamp()`
