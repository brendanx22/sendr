# SendR Security, Reconciliation & Operations Guide

## 1. Pre-Launch Regulatory Boundary
- `parseEnv()` in [src/config/env.ts](file:///c:/Users/nwanz/OneDrive/Documents/Sendr/backend/src/config/env.ts) **refuses to start** if `SIMULATION_MODE=false`.
- Never remove that guard or enable live money movement until legal counsel, compliance programs, and signed partner agreements are in place.

---

## 2. Security Controls Implemented
- **Password & PIN Hashing:** Salted `crypto.scrypt` with `crypto.timingSafeEqual` verification; weak/sequential/repeated 6-digit PINs rejected server-side.
- **Session & Token Management:** Short-lived HS256 JWT access tokens (`15m`) paired with opaque 48-byte refresh tokens stored hashed (`SHA-256`) in PostgreSQL `Session`. Refresh token reuse revokes all active sessions for the user.
- **Brute-Force Protection:**
  - Login: 5 failed attempts → 5-minute lockout (`429 LOGIN_LOCKED`).
  - Transfer PIN: 5 failed attempts → 30-second lockout (`429 PIN_LOCKED`).
  - Auth route rate limiting (`express-rate-limit`).
- **Webhook Security:** Raw-body HMAC-SHA256 verification (`X-Sendr-Signature`), ±300s timestamp replay window (`X-Sendr-Timestamp`), and `PartnerEvent(provider, externalEventId)` idempotent deduplication.
- **RBAC & Account Restrictions:** `/api/v1/admin/*` requires `ADMIN` or `COMPLIANCE` (`ADMIN` required for account status mutations). `SUSPENDED` and `RESTRICTED` accounts are blocked from transactional mutations.
- **Observability Hygiene:** `pino` redacts `authorization`, `cookie`, `password`, `pin`, `token`, and `secret` fields.

---

## 3. Financial Integrity & Reconciliation
- All monetary values use integer minor units (`BigInt` pence for `GBP`, `BigInt` kobo for `NGN`).
- Every funded, settled, or refunded transfer writes idempotent double-entry `LedgerEntry` rows (`DEBIT === CREDIT` per currency).
- Run a live system reconciliation via `GET /api/v1/admin/reconciliation` (requires `ADMIN` or `COMPLIANCE` JWT) to verify:
  - Global `DEBIT === CREDIT` balance per currency.
  - Per-transfer ledger balance.
  - Detection of any funded/settled/refunded transfer missing ledger entries.

---

## 4. Database Migrations, Backup & Recovery (Zero-Budget Local Ops)

### Controlled Migrations
Never edit production or shared PostgreSQL tables manually. Always update `prisma/schema.prisma` and create a migration:
```powershell
npx prisma migrate dev --name <descriptive_change>
```
Deploy pending migrations:
```powershell
npm run prisma:migrate:deploy
```

### Local PostgreSQL Backup & Restore (Docker Compose)
Create a timestamped backup:
```powershell
docker exec sendr_postgres_dev pg_dump -U sendr -d sendr_dev -Fc > sendr_backup.dump
```
Restore into a clean database:
```powershell
docker exec -i sendr_postgres_dev pg_restore -U sendr -d sendr_dev --clean --if-exists < sendr_backup.dump
```

---

## 5. Dependency & Vulnerability Checks
Run regularly before commits and releases:
```powershell
npm audit
npm run lint
npm run build
npm test
```

---

## 6. Production Launch Readiness Gate (Do Not Skip)
Before any real-money pilot:
1. UK FCA / Nigeria CBN regulatory & legal opinion completed.
2. Executed agreements with authorised UK payment collector, FX/liquidity partner, KYC provider, and Nigerian payout partner.
3. Dedicated secrets manager (e.g., AWS Secrets Manager / Vault / cloud secret store) replacing `.env` files.
4. Independent security & penetration test + disaster recovery drill completed.
5. Staging environment (`SIMULATION_MODE=true`) separated from production credentials and databases.
