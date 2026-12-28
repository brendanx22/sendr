# SendR Backend (Phase 2 Foundation)

Modular monolith backend for **SendR** (UK → Nigeria corridor), built with Node.js, TypeScript, Express, PostgreSQL, Prisma, and OpenAPI/Swagger.

> **Pre-Launch Simulation Mode:** `SIMULATION_MODE` is strictly locked to `true`. No real customer funds or live transfers are enabled.

## Local Setup

1. **Install dependencies**
   ```bash
   npm install
   ```

2. **Configure environment**
   Copy `.env.example` to `.env`:
   ```bash
   cp .env.example .env
   ```
   Choose how to run PostgreSQL:
   - **Option A (Docker Compose, free local container on port 5433):**
     ```bash
     docker compose up -d
     ```
     The default `DATABASE_URL` in `.env.example` matches this container.
   - **Option B (Existing local PostgreSQL 18 on port 5432):**
     Create a local database and user (e.g., `sendr_dev`), then update `DATABASE_URL` in `.env`.

3. **Generate Prisma client & apply initial migration**
   ```bash
   npm run prisma:generate
   npm run prisma:migrate:deploy
   ```

4. **Run in development**
   ```bash
   npm run dev
   ```
   - Health check: `GET http://localhost:4000/health`
   - DB readiness: `GET http://localhost:4000/health/ready`
   - OpenAPI JSON: `GET http://localhost:4000/openapi.json`
   - Swagger UI: `http://localhost:4000/docs`
   - Internal Operations Console: `http://localhost:4000/admin`
   - Mailpit (Dev Email UI): `http://localhost:8025`

5. **Optional: Seed synthetic dev accounts**
   ```bash
   npm run db:seed
   ```
   Creates synthetic dev accounts (`admin@sendr.local` and `customer@sendr.local`) in simulation mode only.

6. **Run checks & tests**
   ```bash
   npm run lint
   npm run build
   npm test
   ```

## Architecture & Operations Docs
- [Provider Adapter Architecture](docs/PROVIDER_ADAPTERS.md)
- [Security, Reconciliation & Operations](docs/SECURITY_AND_OPERATIONS.md)
