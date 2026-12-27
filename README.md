<div align="center">
  <img src="docs/banner.svg" alt="Atrium — Hostel Management Banner" width="100%" />

  <br /><br />

  <p>
    <img src="https://img.shields.io/badge/React-18-61DAFB?style=flat-square&logo=react&logoColor=black" alt="React 18" />
    <img src="https://img.shields.io/badge/TypeScript-5.5-3178C6?style=flat-square&logo=typescript&logoColor=white" alt="TypeScript" />
    <img src="https://img.shields.io/badge/Vite-5.4-646CFF?style=flat-square&logo=vite&logoColor=white" alt="Vite" />
    <img src="https://img.shields.io/badge/PostgreSQL-17-4169E1?style=flat-square&logo=postgresql&logoColor=white" alt="PostgreSQL 17" />
    <img src="https://img.shields.io/badge/PostgREST-16.7-111827?style=flat-square&logo=postgresql&logoColor=white" alt="PostgREST" />
    <img src="https://img.shields.io/badge/Tailwind_CSS-3.4-06B6D4?style=flat-square&logo=tailwindcss&logoColor=white" alt="Tailwind CSS" />
    <img src="https://img.shields.io/badge/Self--Hosted-100%25_Local-E06D3B?style=flat-square" alt="Self-Hosted" />
  </p>

  <p>
    <a href="#screenshots">Screenshots</a> ·
    <a href="#5-dark-studio-themes">Themes</a> ·
    <a href="#mobile-first-experience">Mobile</a> ·
    <a href="#features">Features</a> ·
    <a href="#architecture">Architecture</a> ·
    <a href="#quick-start">Quick Start</a> ·
    <a href="#database-schema">Database</a> ·
    <a href="#modular-biometric-api">Biometric API</a> ·
    <a href="#roadmap">Roadmap</a>
  </p>
</div>

---

## What is Atrium?

**Atrium — Hostel Management** is an open-source, self-hosted residential operations platform built for hostels, campus dormitories, and student housing.

Instead of relying on cloud vendor lock-in or fragmented spreadsheets, Atrium gives wardens and campus administrators a single, dark-first control plane for:
- **Multi-level property hierarchy** (`Building → Block → Floor → Room → Resident`)
- **Resident onboarding, room occupancy & Room Exchange transfers**
- **Flexible attendance scheduling** (minute-precision & overnight windows, auto-absent automation)
- **Interactive Attendance Calendar, Leave Management & Holiday Periods**
- **Daily Tracking Reports & CSV / Bulk Exports**
- **Pluggable Biometric Recognition** (decoupled so you can attach any vision/AI service via `VITE_RECOGNITION_URL`)

---

## Screenshots

### Executive Command Dashboard *(Obsidian Ember — Default)*
<p align="center">
  <img src="docs/screenshots/dashboard-obsidian.png" alt="Atrium Dashboard — Obsidian Ember" width="100%" />
</p>

### Architectural Split-Screen Login
<p align="center">
  <img src="docs/screenshots/login.png" alt="Atrium Login Screen" width="100%" />
</p>

---

## 5 Dark Studio Themes

Atrium ships with **zero harsh white backgrounds** and **zero lavender/purple templates**. Switch palettes live from the top bar with instant pre-paint persistence (`atrium-theme`):

| Theme | Canvas | Surface | Primary Accent | Character |
| :--- | :---: | :---: | :---: | :--- |
| **Obsidian Ember** *(default)* | `#0B0C0F` | `#14161C` | `#E06D3B` | Warm charcoal & burnt terracotta |
| **Pitch Black** | `#000000` | `#0C0C0E` | `#F4F4F5` | True OLED `#000000` black & silver-white |
| **Midnight Cobalt** | `#0A0E16` | `#121824` | `#3B82F6` | Deep enterprise navy & steel blue |
| **Arctic Cyan** | `#0B0D10` | `#12161A` | `#1AC8E8` | Cool titanium graphite & glacier cyan |
| **Crimson Carbon** | `#0B0B0B` | `#141414` | `#EA2848` | Pure matte carbon & signal crimson |

<table>
  <tr>
    <td width="50%" align="center">
      <strong>Pitch Black (True OLED #000000)</strong><br /><br />
      <img src="docs/screenshots/dashboard-pitch.png" alt="Pitch Black OLED Theme" width="100%" />
    </td>
    <td width="50%" align="center">
      <strong>Arctic Cyan</strong><br /><br />
      <img src="docs/screenshots/dashboard-arctic.png" alt="Arctic Cyan Theme" width="100%" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <strong>Crimson Carbon</strong><br /><br />
      <img src="docs/screenshots/dashboard-crimson.png" alt="Crimson Carbon Theme" width="100%" />
    </td>
    <td width="50%" align="center">
      <strong>Obsidian Ember (Default)</strong><br /><br />
      <img src="docs/screenshots/dashboard-obsidian.png" alt="Obsidian Ember Theme" width="100%" />
    </td>
  </tr>
</table>

---

## Mobile-First Experience

Built for wardens walking hostel corridors on a phone: zero horizontal overflow (`390×844` verified), native bottom navigation bar (`Overview`, `Attend`, `Calendar`, `Buildings`, `More`), slide-over drawer with scroll lock, 2×2 KPI grids, and safe-area padding.

<table>
  <tr>
    <td width="33%" align="center">
      <strong>Mobile Login</strong><br /><br />
      <img src="docs/screenshots/mobile-login.png" alt="Mobile Login" width="100%" />
    </td>
    <td width="33%" align="center">
      <strong>Mobile Overview</strong><br /><br />
      <img src="docs/screenshots/mobile-dashboard.png" alt="Mobile Dashboard" width="100%" />
    </td>
    <td width="33%" align="center">
      <strong>Mobile Calendar</strong><br /><br />
      <img src="docs/screenshots/mobile-calendar.png" alt="Mobile Calendar" width="100%" />
    </td>
  </tr>
</table>

---

## Features

### 1. Residential & Property Management
- **Full Hierarchy CRUD:** Create, edit, and delete **Buildings**, **Blocks**, **Floors**, and **Rooms** with live capacity and occupancy counters.
- **Resident Directory:** Add and edit student/resident profiles with registration numbers, phone contacts, room assignment, and reference photo upload.
- **Room Exchange:** Transfer or swap residents between rooms and buildings in a dedicated workflow.
- **Password-Protected Destructive Actions:** Deleting residents or sensitive records requires live administrator password verification via `SECURITY DEFINER` database RPCs.

### 2. Attendance, Calendar & Leave Operations
- **Flexible Scheduling:** Minute-precision start/end time picker supporting both daytime and **overnight windows** (e.g., `22:00 – 06:00`), plus optional auto-mark absent after window close.
- **Interactive Calendar:** Month & year selectors across all date pickers, daily status indicators (`Present`, `Absent`, `Leave`, `Holiday`), and single-range **Holiday Period** marking.
- **Daily Tracking Report:** Filter by date and building, inspect `Present`, `Absent`, and `Leave` tabs, and export via **CSV** or **Bulk Export**.
- **Analytics & Performance:** 7-day attendance pulse, historical daily/weekly/monthly trends, building comparisons, and biometric recognition telemetry.

### 3. Security & UX Craft
- **Real Local Authentication:** `public.app_users` with `pgcrypto` bcrypt (cost 12), signed HS256 JWT sessions, automatic `401` session-expiry handling, and zero `anon` table access under PostgreSQL RLS.
- **Choreographed Login Transition:** Smooth frosted architectural handoff curtain from Login into the Dashboard (`prefers-reduced-motion` aware).
- **3-Second Auto-Dismiss Notifications:** Centralized `TOAST_DURATION_MS = 3000` across both Radix Toast and Sonner.

---

## Architecture

Atrium runs 100% locally with no external cloud dependencies:

```mermaid
flowchart LR
  UI["React 18 + Vite + TS\n(localhost:3000)"] -->|"Auth / Storage / REST\n(JWT Bearer)"| GW["Local Python Gateway\n(backend/local_supabase_gateway.py\nlocalhost:54321)"]
  GW -->|"psycopg2 / RPCs\n(bcrypt + JWT)"| PG["PostgreSQL 17\n(127.0.0.1:54322)"]
  GW -->|"REST Proxy"| PR["PostgREST 16.7\n(127.0.0.1:54320)"]
  PR --> PG
  UI -.->|"Optional\nVITE_RECOGNITION_URL"| AI["Modular Biometric API\n(v2 Vision Engine)"]
```

### Local Gateway Endpoints (`http://localhost:54321`)
| Prefix | Purpose |
| :--- | :--- |
| `POST /auth/v1/login` | Verifies credentials against `auth_verify_login` RPC and issues an HS256 JWT |
| `GET /auth/v1/me` | Validates active bearer token and returns current user claims |
| `/rest/v1/*` | Proxies authenticated PostgREST table queries and `SECURITY DEFINER` RPCs |
| `/storage/v1/*` | Serves and persists local resident photos and attendance captures |

---

## Database Schema

All schema and security definitions live in [`supabase/migrations/`](supabase/migrations/):

| Migration | Contents |
| :--- | :--- |
| [`0001_init.sql`](supabase/migrations/0001_init.sql) | Core tables: `buildings`, `blocks`, `floors`, `rooms`, `students`, `attendance`, `attendance_settings`, `recognition_confidence`, indexes & foreign keys |
| [`0002_auth.sql`](supabase/migrations/0002_auth.sql) | `pgcrypto`, `app_users` (bcrypt cost 12), RLS policies, `anon` lockdown, and RPCs (`auth_verify_login`, `verify_password`, `change_password`, `get_my_profile`, `update_my_profile`, `delete_student_with_password`) |
| [`0003_flexible_attendance_times.sql`](supabase/migrations/0003_flexible_attendance_times.sql) | Updates `attendance_settings` time constraint (`start_time <> end_time`) to support overnight attendance windows |
| [`0004_leave_times.sql`](supabase/migrations/0004_leave_times.sql) | Adds optional `leave_start_time` and `leave_end_time` timestamps to `attendance` for exact departure/return tracking |

---

## Quick Start

### 1. Prerequisites
- **Node.js** 18+ and **npm**
- **Python** 3.11+

### 2. One-Command Local Setup (Windows)
Run the bootstrap script once — it downloads portable **PostgreSQL 17** and **PostgREST**, applies all SQL migrations, generates a fresh random JWT secret & `.env`, creates `.venv`, and installs all dependencies automatically:

```powershell
.\setup-local.ps1
```

### 3. Launch Atrium
Start the complete local stack (PostgreSQL 17, PostgREST, Local Gateway, and Vite):
```powershell
.\start-local.ps1
```

Stop all background services cleanly:
```powershell
.\stop-local.ps1
```

Open **`http://localhost:3000`** in your browser.

> **Default Local Admin Login:** `admin` / `admin123` *(update anytime from **Profile**).*

*(Optional: to customize the gateway URL or plug in a v2 biometric engine, see [`.env.example`](.env.example).)*

---

## Modular Biometric API

Atrium is intentionally decoupled from legacy AI models. When `VITE_RECOGNITION_URL` is unset, the Recognition Engine card runs cleanly in **Standby — Ready for v2** mode with zero failed network calls.

To plug in your own face recognition or vision backend (InsightFace, ArcFace, FaceNet, etc.), implement two endpoints and set `VITE_RECOGNITION_URL`:

1. **`GET /api/status`**
   ```json
   {
     "status": "online",
     "model_info": {
       "device": "cuda:0",
       "known_faces": 1240,
       "threshold": 0.8,
       "model_type": "ArcFace + RetinaFace"
     }
   }
   ```
2. **`POST /process-attendance`** (`multipart/form-data` with field `image`)
   ```json
   {
     "success": true,
     "studentName": "Aarav Sharma",
     "regNo": "2026CS042",
     "confidence": 0.94
   }
   ```

---

## Project Structure

```text
├── backend/                     # Local Python Auth, REST proxy & Storage gateway
│   ├── auth_common.py           # JWT signing/verification & shared auth helpers
│   └── local_supabase_gateway.py
├── docs/
│   ├── banner.svg               # Repository hero banner
│   └── screenshots/             # Desktop, multi-theme & mobile screenshots
├── public/brand/                # Atrium logo, icon & favicon assets
├── src/
│   ├── api/                     # Attendance & modular recognition API client
│   ├── components/
│   │   ├── attendance/          # Attendance form, scheduler, calendar & leave dialogs
│   │   ├── auth/                # LoginForm, ProtectedRoute, WorkspaceTransitionOverlay
│   │   ├── buildings/           # Building, block, floor & room management UI
│   │   ├── dashboard/           # RecognitionStats, AttendanceStats & trend charts
│   │   ├── export/              # Bulk & CSV export modal
│   │   ├── layout/              # Responsive sidebar + mobile bottom navigation shell
│   │   ├── shared/              # BrandLogo, ThemeToggle, TimePicker, ConfirmPasswordDialog
│   │   ├── students/            # Resident forms, cards & photo uploader
│   │   └── ui/                  # shadcn/ui primitives
│   ├── contexts/                # AuthContext & ThemeProvider
│   ├── hooks/                   # React Query hooks & 3-second toast manager
│   ├── lib/                     # Centralized theme, brand, config, constants & HTTP
│   ├── pages/                   # Route-level pages
│   └── utils/                   # Date/time formatting, exports & domain helpers
├── supabase/migrations/         # PostgreSQL 17 schema & auth migrations
├── .env.example                 # Environment variable template
├── start-local.ps1              # One-command local stack launcher (Windows)
└── stop-local.ps1               # Clean shutdown script
```

---

## Scripts

| Command | Description |
| :--- | :--- |
| `npm run dev` | Start Vite dev server at `http://localhost:3000` |
| `npm run build` | Build production bundle into `dist/` |
| `npm run lint` | Run ESLint across the repository |
| `npx tsc --noEmit -p tsconfig.app.json` | Run strict TypeScript type-checking |

---

## Roadmap

- [x] Self-hosted PostgreSQL 17 + PostgREST + local Auth/Storage gateway
- [x] 5 Dark Studio Themes with true OLED Pitch Black & pre-paint persistence
- [x] Mobile-first shell with bottom tab navigation & zero horizontal overflow
- [x] Choreographed login-to-dashboard transition & 3-second auto-dismiss toasts
- [ ] v2 Modular Biometric Recognition Engine (new vision pipeline)
- [ ] Docker Compose one-command deployment for Linux / macOS / Windows
