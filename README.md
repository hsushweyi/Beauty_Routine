# BeautyRoutine — Skincare Routine Timer & Logger

An **offline-first** skincare routine timer, ingredient conflict checker, PAO (Period After Opening) shelf tracker, and progress logger built with **Flutter** and an optional **FastAPI + MongoDB** cloud sync backend.

---

## Key Features

### Flutter App (`flutter_app`)
- **Routine Builder & Starter Templates**: Create Morning/Evening/Custom skincare routines with ordered steps (`10s` to `30m` per step), auto-advance mode, and reminder times.
- **Active Step Timer**: Guided countdown timer with wakelock support, Text-to-Speech (TTS), audio/vibration feedback, and crash recovery for interrupted sessions.
- **Active Ingredient Conflict Engine**: Automatically flags incompatible active ingredients (e.g., *Retinol + AHA/BHA*, *Vitamin C + Benzoyl Peroxide*, *Copper Peptides + Acids*) with `warning` and `highRisk` alerts and guidance.
- **Product Shelf & PAO Tracker**: Track opened dates and Period After Opening (`1–60` months) to monitor `active`, `expiring_soon` (≤ 14 days), and `expired` products, with local notifications.
- **Progress Logging & Streaks**: Calendar view (`table_calendar`), completion logs, current/longest streaks, skin condition emojis, notes, and encrypted progress photos with a before/after slider.
- **Privacy & Security**:
  - AES-256-CBC encryption for stored progress photos.
  - Optional App Lock via 4-digit PIN (salted SHA-256) and Biometric authentication (`local_auth`).
- **Data Export**: Export routines, product shelf items, and completion logs to **CSV** or **PDF** and share via `share_plus`.
- **Optional Cloud Sync**: Offline-first `SharedPreferences` persistence with Last-Write-Wins synchronization to the FastAPI backend.

### Backend API (`backend`)
- **FastAPI + Motor/Beanie (MongoDB)** with automatic **in-memory fallback** when MongoDB is unavailable.
- **Last-Write-Wins Sync** (`/api/v1/sync`) across routines, products, and completion logs.
- **Server-side Validation & Engines**: Ingredient conflict checking, PAO expiry calculation, and streak summaries.
- **Security Headers & Optional TLS**: Adds `Strict-Transport-Security`, `X-Content-Type-Options`, and `X-Frame-Options` headers, plus optional TLS configuration.

---

## Project Structure

```text
BeautyRoutine/
├── backend/                     # FastAPI + MongoDB (Beanie ODM) sync backend
│   ├── app/
│   │   ├── config/              # Settings (.env) and MongoDB DatabaseManager
│   │   ├── controllers/         # Business logic, conflict rules, PAO, sync
│   │   ├── models/              # Beanie documents & enums
│   │   ├── routes/              # /api/v1 FastAPI endpoints
│   │   ├── schemas/             # Pydantic v2 request/response schemas
│   │   └── main.py              # FastAPI app entry point & middleware
│   ├── tests/                   # Pytest unit & integration tests
│   └── requirements.txt
└── flutter_app/                 # Flutter client (BLoC / Cubit architecture)
    ├── lib/
    │   ├── constants/           # API endpoints, storage keys, theme, rules
    │   ├── logic/               # BLoCs, Cubits, conflict & PAO domain engines
    │   ├── models/              # Immutable data models
    │   ├── repositories/        # Routine, Product, Log, Sync repositories
    │   ├── services/            # Local/file storage, security, TTS/audio, export
    │   ├── ui/                  # Screens & reusable widgets
    │   └── main.dart            # App entry point
    ├── test/                    # Flutter unit & BLoC tests
    └── pubspec.yaml
```

---

## Getting Started

### 1. Backend Setup (`backend/`)

**Prerequisites:** Python 3.11+ (3.13+ supported) and optionally MongoDB (falls back to in-memory storage if MongoDB is not running).

```bash
cd backend
python -m venv venv
# Windows (PowerShell):
.\venv\Scripts\Activate.ps1
# macOS/Linux:
# source venv/bin/activate

pip install -r requirements.txt
```

Configure environment variables in `backend/.env` as needed:

| Variable | Default | Description |
| :--- | :--- | :--- |
| `APP_NAME` | `Skincare Routine Timer & Logger API` | FastAPI application title |
| `APP_VERSION` | `1.2.0` | API version |
| `MONGODB_URI` | `mongodb://localhost:27017` | MongoDB connection string |
| `MONGODB_DB_NAME` | `skincare_routine_db` | MongoDB database name |
| `TLS_ENABLED` | `false` | Enable TLS when `ssl_certfile` and `ssl_keyfile` are set |
| `CORS_ORIGINS` | `*` | Comma-separated allowed CORS origins |

Run the API server:

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Interactive API docs will be available at `http://localhost:8000/docs`.

#### Run Backend Tests

```bash
cd backend
pytest
```

---

### 2. Flutter App Setup (`flutter_app/`)

**Prerequisites:** Flutter SDK (Dart SDK `>=3.3.0 <4.0.0`).

```bash
cd flutter_app
flutter pub get
flutter run
```

> **Note on Backend URL:** By default, `ApiEndpoints.localDevBaseUrl` in `lib/constants/api_endpoints.dart` points to `http://10.0.2.2:8000` (Android emulator localhost) and `ApiEndpoints.defaultBaseUrl` is `https://api.beautyroutine.local`. Update the base URL in `SettingsScreen` / `ApiEndpoints` to match your local or production server if testing cloud sync.

#### Run Flutter Tests & Analysis

```bash
cd flutter_app
flutter analyze
flutter test
```

---

## Backend API Endpoints (`/api/v1`)

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/v1/health` | Server & database connectivity status (`mongodb` or `in_memory_fallback`) |
| `GET` | `/api/v1/routines/templates` | Retrieve starter routine templates |
| `POST` | `/api/v1/routines/check-conflicts` | Check a list of routine steps for active ingredient conflicts |
| `GET` | `/api/v1/routines` | List saved routines for a `user_id` |
| `POST` | `/api/v1/routines` | Create or update a routine |
| `DELETE` | `/api/v1/routines/{client_id}` | Soft-delete a routine |
| `GET` | `/api/v1/products` | List product shelf items with computed PAO expiry status |
| `POST` | `/api/v1/products` | Create or update a product |
| `DELETE` | `/api/v1/products/{client_id}` | Soft-delete a product |
| `GET` | `/api/v1/logs` | List completion logs |
| `POST` | `/api/v1/logs` | Save a completion log |
| `GET` | `/api/v1/logs/streaks` | Calculate current streak, longest streak, and total completions |
| `POST` | `/api/v1/sync` | Perform Last-Write-Wins cloud sync for routines, products, and logs |
