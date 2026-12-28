# SendR Architecture, Backend & Frontend Integration Guide

**Last Updated:** 2026-12-28  
**Initial Corridor:** United Kingdom → Nigeria (`GBP → NGN`)  
**Mode:** Pre-Launch Simulation (`SIMULATION_MODE=true`)

---

## 1. Ownership & Intellectual Property Note

SendR is currently pre-incorporation with two active co-founders contributing to software development (proposed equity understanding: Brendan Nwanze 50%, Co-founder 30%, Unallocated 20%).
- Neither founder has exclusive ownership hardcoded into the software or infrastructure.
- All code is maintained under standard repository source control in `sendr/` and `backend/`, with no personal-account vendor lock-in. Formal IP assignment agreements should be executed upon company incorporation.

---

## 2. System Architecture

SendR uses a **two-part zero-budget modular monolith**:

1. **Frontend ([sendr/](../../)):** Flutter (Dart `^3.11.5`), Riverpod state management, `go_router` navigation, `Dio` HTTP client, `flutter_secure_storage` for tokens, and integer minor-unit `Money`.
2. **Backend ([backend/](../../../backend/)):** Node.js (`v24`), TypeScript (strict), Express, PostgreSQL (`postgres:16-alpine` via Docker Compose), Prisma ORM + controlled SQL migrations, Zod validation, Pino structured logging with secret redaction, and OpenAPI 3.0.3 / Swagger UI.

### Key Architectural Decisions
- **Modular monolith over microservices:** Keeps development fast and maintainable by two founders while cleanly separating modules (`auth`, `users`, `kyc`, `beneficiaries`, `funding`, `recurring`, `quotes`, `transfers`, `ledger`, `webhooks`, `notifications`, `support`, `admin`).
- **Integer minor-unit money everywhere:** Backend uses `BigInt` (`pence` for `GBP`, `kobo` for `NGN`) with half-up division and rational exchange rates (`rateNum / rateDen`). Frontend uses `Money(int minorUnits, String currencyCode)`.
- **Provider adapter interfaces:** KYC (`KycProvider`), bank name lookup (`BankLookupProvider`), FX rates (`FxProvider`), funding (`PaymentProvider`), and payout (`PayoutProvider`) sit behind interfaces in `backend/src/providers/` with deterministic mock adapters for simulation.
- **Explicit Test Mode visibility:** Every backend quote/KYC/transfer/receipt response includes `isSimulated: true`, and the Flutter UI renders `TEST MODE` / `SIMULATED` / `TEST RECEIPT` badges so test transfers are never confused with real money movement.

---

## 3. Database Schema (Prisma + PostgreSQL)

Applied via controlled migrations in `backend/prisma/migrations/`:
- `0001_init`: `User`, `Session`, `VerificationToken`, `Consent`, `IdentityCheck`, `Beneficiary`, `Quote`, `Transfer`, `TransferStateTransition`, `FundingAttempt`, `PayoutInstruction`, `LedgerAccount`, `LedgerEntry`, `PartnerEvent`, `Refund`, `RiskCase`, `SupportCase`, `Notification`, `AuditEvent`.
- `20261228083113_auth_profile_fields`: adds `nationalityIso`, `gender`, `detailsCompletedAt`, `failedLoginAttempts`, and `loginLockedUntil` to `User`.
- `20261228090617_recurring_funding_wallet`: adds `simulatedBalanceMinor` on `User` plus `FundingSource` and `RecurringTransfer` models (`FundingSourceType`, `RecurringFrequency`).

---

## 4. Transfer State Machine & Double-Entry Ledger

Transfers follow a backend-enforced 16-state machine (`backend/src/modules/transfers/transferStateMachine.ts`):

```text
DRAFT → QUOTED → AWAITING_FUNDING → FUNDING_PENDING → FUNDED
  → COMPLIANCE_REVIEW → SETTLEMENT_PENDING → PAYOUT_PENDING → PAID
```

Exception paths:
- Card/funding failure → `REJECTED`
- Compliance flag (`purpose === "REVIEW"`) → `MANUAL_REVIEW` + open `RiskCase` (resolved via `/api/v1/admin/reviews/:id/resolve` to `PAID` or `REFUNDED`)
- Payout failure → `PAYOUT_FAILED` → `REFUND_PENDING` → `REFUNDED`

Every funded, paid, or refunded transfer posts idempotent balanced `LedgerEntry` pairs (`DEBIT === CREDIT` per currency) verified via `GET /api/v1/admin/reconciliation`.

---

## 5. Backend API Surface (`/api/v1`)

| Domain | Endpoints |
|---|---|
| **Health & Docs** | `GET /health`, `GET /health/ready`, `GET /openapi.json`, `GET /docs`, `GET /admin` |
| **Auth** | `POST /auth/register`, `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `POST /auth/verify-email`, `POST /auth/resend-verification`, `POST /auth/forgot-password`, `POST /auth/reset-password` |
| **Profile & PIN** | `GET /me`, `PATCH /me`, `GET /me/security`, `DELETE /me/sessions/:id`, `POST /me/pin`, `POST /me/pin/verify` |
| **KYC (Mock)** | `GET /kyc/status`, `GET /kyc/checks`, `POST /kyc/checks`, `POST /kyc/checks/:id/simulate-resolve` |
| **Beneficiaries** | `GET /beneficiaries/banks`, `POST /beneficiaries/resolve-account`, `GET /beneficiaries`, `POST /beneficiaries`, `GET /beneficiaries/:id`, `PATCH /beneficiaries/:id`, `DELETE /beneficiaries/:id` |
| **Funding & Wallet** | `GET /funding-sources`, `POST /funding-sources`, `PATCH /funding-sources/:id/default`, `DELETE /funding-sources/:id`, `GET /wallet/balance`, `POST /wallet/top-up` (`isSimulated: true`) |
| **Recurring** | `GET /recurring`, `POST /recurring`, `PATCH /recurring/:id`, `DELETE /recurring/:id` (rates locked at execution time only) |
| **Quotes (Mock FX)** | `GET /quotes/rate`, `POST /quotes`, `GET /quotes/:id` |
| **Transfers** | `POST /transfers` (requires `Idempotency-Key` + approved KYC), `GET /transfers`, `GET /transfers/:id`, `GET /transfers/:id/receipt`, `POST /transfers/:id/cancel` |
| **Notifications** | `GET /notifications`, `POST /notifications/read-all`, `PATCH /notifications/:id/read` |
| **Webhooks** | `POST /webhooks/:provider` (HMAC-SHA256 + ±300s timestamp replay check + deduplication) |
| **Support** | `POST /support`, `GET /support`, `GET /support/:id` |
| **Admin (RBAC)** | `GET /admin/users`, `PATCH /admin/users/:id/status`, `GET /admin/transfers`, `GET /admin/reviews`, `POST /admin/reviews/:id/resolve`, `POST /admin/kyc/:checkId/decision`, `GET /admin/support`, `PATCH /admin/support/:id`, `GET /admin/audit-events`, `GET /admin/reconciliation` |

---

## 6. Flutter Client Integration (`sendr/`)

- `lib/src/core/config/app_config.dart`: switches between standalone offline mocks (`USE_BACKEND_API=false`, used by default widget/unit tests) and the live backend (`--dart-define=USE_BACKEND_API=true`).
- `lib/src/core/network/api_client.dart`: `Dio` client with automatic Bearer token injection, single-flight refresh token rotation on `401`, and `SecureTokenStorage`.
- Service adapters added cleanly alongside existing mock classes:
  - `AuthService` (`auth_service.dart`) + `LoginScreen` password-reset support
  - `ApiPinService` & `ApiProfileService` (`onboarding_services.dart`)
  - `ApiKycService` (`kyc_service.dart`)
  - `ApiRecipientService` (`recipient_service.dart`)
  - `ApiQuoteService` (`quote_service.dart`)
  - `ApiPaymentService` (`payment_service.dart`) & `ApiTransferService` (`transfer_service.dart`) + PIN forwarding in `SendConfirmScreen` / `SendFlowController`
  - `FundingService` (`funding_service.dart`), UK GBP `AddBankScreen` & `AddCardScreen`, `WalletBalanceNotifier` (`/wallet/balance`, `/wallet/top-up`), `RecurringService` (`/recurring`, integer `Money` amounts, create/edit/delete)
  - `LimitsScreen` (`/quotes/rate`), `AuditLogScreen` (`/me/security`), `TwoFactorAuthScreen` (6-digit `PinService`), `NotificationsService` (`notifications_service.dart`) & `HelpSupportScreen` (`demo_feature_screens.dart`)

---

## 7. Test Coverage Summary

- **Backend (`cd backend && npm test`):** 13 test files, 44 tests (unit + PostgreSQL integration covering auth, lockouts, refresh reuse detection, KYC statuses, NUBAN validation, funding sources CRUD, simulated GBP wallet balance/top-up/debit, recurring transfers CRUD, minor-unit quotes, transfer state machine, idempotency, card decline, payout failure refunds, signed webhooks, RBAC admin isolation, support cases, and ledger reconciliation).
- **Frontend (`cd sendr && flutter test`):** 13 test files covering money arithmetic, country/corridor config, validators, routing guards, mock flows, widget screens, and `ApiClient`/service adapters (including recurring, funding, and wallet integration).
