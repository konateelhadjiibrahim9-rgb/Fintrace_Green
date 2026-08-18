---
name: testing-fintrace
description: How to run and test the FinTrace Green stack (backend API, admin panel, Flutter web), including admin login seeding quirks
---

# Testing FinTrace Green

## Stack startup
- `docker compose up -d --build` at repo root starts backend :3000, admin panel :5174, redis :6379, nginx :80.
- Health check: `curl http://localhost:3000/api/health` → `{"status":"ok","service":"FinTrace API",...}`.
- Flutter web: `flutter build web --release` then serve statically, e.g. `cd build/web && python3 -m http.server 8080`. App boots to `/#/welcome` onboarding; "Se connecter" link at bottom reaches the login screen.

## Admin panel login (important quirks)
- Admin panel login (`admin-panel/src/context/AuthContext.jsx`) signs in via the **Firebase client SDK** (project `fintrace-green-pro`, config hardcoded in `admin-panel/src/lib/firebase.js`), then calls `GET /api/auth/me`. So the admin must exist in **Firebase Auth** with the right password AND have a Firestore `users/{uid}` doc with `role` in `[admin, superadmin, super_admin]` and `status: active`.
- The backend `POST /api/auth/admin/login` (auth.service.js `loginAdmin`) reads `users/{uid}` or `admin_users/{uid}` — NOT the `admins` collection.
- `npm run seed:admin` (backend) writes only to the `admins` collection and does NOT create a Firebase Auth user — it is NOT sufficient for admin panel login. It also requires env vars `FIREBASE_CLIENT_EMAIL`/`FIREBASE_PRIVATE_KEY`; extract them from `backend/serviceAccountKey.json` before running.
- Working approach: use a small firebase-admin script (with `backend/serviceAccountKey.json`) to (1) `auth.updateUser(uid, {password, disabled:false})` for `admin@fintrace.ci` and (2) set `users/{uid}` fields `role: 'superadmin'`, `status: 'active'`, `isActive: true`. Known-good credentials after this: `admin@fintrace.ci` / `FinTrace@SuperAdmin2026!`.
- Verify via API before UI: `curl -X POST http://localhost:3000/api/auth/admin/login -H 'Content-Type: application/json' -d '{"email":"admin@fintrace.ci","password":"FinTrace@SuperAdmin2026!"}'` should return `success:true` with a token.
- Warning: this talks to the REAL Firebase project (`fintrace-green-pro`). Only touch the local admin seed account; avoid destructive scripts (`reset-admin.js`, `fix-remove-*`).

## Admin panel pages
- Routes (App.jsx): `/login`, `/` dashboard, `/users`, `/subscriptions`, `/transactions`, `/admins`, `/audit-log`, `/analytics`, `/settings`. API base defaults to `http://localhost:3000/api`.
