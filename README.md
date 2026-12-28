# SendR — Your Financial Connection to Home

**Initial Corridor:** United Kingdom → Nigeria (`GBP → NGN`)  
**Stage:** Pre-launch / Pre-incorporation (**Simulation Mode Only**)

> **Regulatory & Safety Notice:** Real financial transactions, customer fund collection, and live KYC/payment/payout integrations are **strictly disabled**. Do not disable `SIMULATION_MODE=true` or onboard real customers until formal legal advice, FCA/CBN regulatory confirmations, and executed partner agreements are in place.

---

## Repository Structure

```text
Sendr/
├── sendr/      # Flutter cross-platform frontend (Riverpod + go_router + minor-unit Money)
└── backend/    # Node.js + TypeScript + Express + PostgreSQL + Prisma modular monolith
```

---

## Quick Start (Zero-Budget Local Stack)

### 1. Start PostgreSQL & Mailpit (Docker Compose)
```powershell
cd backend
Copy-Item .env.example .env
docker compose up -d
```

### 2. Apply Migrations, Seed Synthetic Test Accounts & Start Backend
```powershell
npm install
npm run prisma:generate
npm run prisma:migrate:deploy
npm run db:seed
npm run dev
```
- **API Base:** `http://localhost:4000/api/v1`
- **Swagger / OpenAPI Docs:** `http://localhost:4000/docs`
- **Internal Admin Ops Console:** `http://localhost:4000/admin` (`admin@sendr.local` / `SendrAdminDev!2026`)
- **Mailpit Dev Email Inbox:** `http://localhost:8025`

### 3. Run Flutter App Connected to Backend
```powershell
cd ..\sendr
flutter run --dart-define=USE_BACKEND_API=true
```
*(Android emulator automatically targets `http://10.0.2.2:4000/api/v1`; override with `--dart-define=API_BASE_URL=http://<YOUR_LAN_IP>:4000/api/v1` for physical devices.)*

---

## Documentation Index
- **CI Pipeline:** [ci.yml](.github/workflows/ci.yml) runs backend lint/build/PostgreSQL integration tests and Flutter analyze/tests on push & PR.
- **Flutter & End-to-End Integration Architecture:** [sendr/doc/architecture_and_integration.md](sendr/doc/architecture_and_integration.md)
- **Backend Provider Adapters & QA Hooks:** [backend/docs/PROVIDER_ADAPTERS.md](backend/docs/PROVIDER_ADAPTERS.md)
- **Backend Security, Reconciliation & Ops:** [backend/docs/SECURITY_AND_OPERATIONS.md](backend/docs/SECURITY_AND_OPERATIONS.md)
- **Product Requirements & Feature List:** [sendr/doc/SendR_PRD-merged.md](sendr/doc/SendR_PRD-merged.md), [sendr/doc/features.md](sendr/doc/features.md)
