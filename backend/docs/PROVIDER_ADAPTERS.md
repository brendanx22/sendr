# SendR Provider Adapter Architecture

> **Pre-Launch Guard:** SendR currently runs exclusively in `SIMULATION_MODE=true`. No real financial transactions, live KYC checks, or customer fund collections are active. Live providers must **not** be connected until the founders obtain formal legal advice, regulatory confirmations, and executed partner agreements.

---

## Overview

All external financial and compliance dependencies sit behind narrow TypeScript interfaces in `src/providers/`. Core business logic (`QuotesService`, `TransfersService`, `KycService`, `BeneficiariesService`) depends only on those interfaces—never on a vendor SDK directly.

| Domain | Interface | Current Mock Adapter | Location |
|---|---|---|---|
| Identity Verification | `KycProvider` | `MockKycProvider` | [src/providers/kyc/](file:///c:/Users/nwanz/OneDrive/Documents/Sendr/backend/src/providers/kyc/kyc.provider.ts) |
| Nigerian Bank Lookup | `BankLookupProvider` | `MockBankLookupProvider` | [src/providers/payout/](file:///c:/Users/nwanz/OneDrive/Documents/Sendr/backend/src/providers/payout/bankLookup.provider.ts) |
| FX Quote Rate | `FxProvider` | `MockFxProvider` | [src/providers/fx/](file:///c:/Users/nwanz/OneDrive/Documents/Sendr/backend/src/providers/fx/fx.provider.ts) |
| UK Customer Funding | `PaymentProvider` | `MockPaymentProvider` | [src/providers/payments/](file:///c:/Users/nwanz/OneDrive/Documents/Sendr/backend/src/providers/payments/payment.provider.ts) |
| Nigerian Payout | `PayoutProvider` | `MockPayoutProvider` | [src/providers/payout/](file:///c:/Users/nwanz/OneDrive/Documents/Sendr/backend/src/providers/payout/payout.provider.ts) |

---

## Deterministic Mock QA Triggers (Simulation Only)

- **KYC (`MockKycProvider`):**
  - Default / `scenario: "APPROVE"` → `APPROVED`
  - `lastName: "Reject"` or `scenario: "REJECT"` → `REJECTED`
  - `lastName: "More" | "Review"` or `scenario: "REQUIRES_REVIEW"` → `REQUIRES_REVIEW`
  - `lastName: "Pending"` or `scenario: "PENDING"` → `PENDING`
  - `lastName: "Expired"` or `scenario: "EXPIRED"` → `EXPIRED`
- **Bank Lookup (`MockBankLookupProvider`):**
  - `accountNumber: "0000000000"` → `404 ACCOUNT_NOT_FOUND`
  - `accountNumber` ending in `9999` → resolves to `"Test Fail Recipient"` (triggers simulated payout failure on transfer)
- **Payment (`MockPaymentProvider`):**
  - `totalToPayMinor % 100 === 13` (e.g. `£50.39` + `£1.74` fee = `£52.13`) → `FAILED` (`REJECTED` transfer)
  - `executionMode: "ASYNC"` → returns `PENDING` and waits for signed `POST /api/v1/webhooks/mock_payment`
- **Payout (`MockPayoutProvider`):**
  - Recipient name containing `"Fail"` → `FAILED` (automatically triggers `PAYOUT_FAILED` → `REFUND_PENDING` → `REFUNDED` + balanced ledger reversal)
  - `executionMode: "ASYNC"` → returns `PENDING` and waits for signed `POST /api/v1/webhooks/mock_payout`
- **Simulated Wallet & Funding (`FundingService` / `RecurringService`):**
  - UK `GBP` bank accounts (6-digit sort code + 8-digit account number) and debit cards are stored as sandbox `FundingSource` records (`isSimulated: true`); Open Banking/card tokenization is not connected yet.
  - `User.simulatedBalanceMinor` holds an integer-pence sandbox wallet balance (`POST /api/v1/wallet/top-up`, atomic debit on `paymentMethod: "SIMULATED_WALLET"` transfers, automatic credit back on cancel/refund).
  - `RecurringTransfer` schedules persist in PostgreSQL with `sendAmountMinor` and enforce `ratePolicy: "LOCKED_AT_EXECUTION_ONLY"`.

---

## Partner Integration Checklist (Required Before Replacing Any Mock)

1. **Regulatory & Legal Sign-Off:** Confirm FCA/PSD2/EMI authorization path in the UK and CBN/PSP payout licensing in Nigeria (including any settlement rail rules).
2. **Contracted Sandbox Credentials:** Store sandbox API keys and webhook secrets strictly in environment variables / secrets manager (never commit to Git).
3. **Webhook Authentication:** Implement the partner's documented signature & timestamp verification inside a provider-specific verifier before calling `WebhooksService`. Keep `PartnerEvent` unique `(provider, externalEventId)` deduplication enabled.
4. **Idempotency Propagation:** Pass SendR's internal idempotency key (`fund_<transferId>`, `payout_<transferId>`) to the partner API on every request.
5. **Currency & Precision:** Convert partner amounts to/from integer minor units (`bigint` pence/kobo) at the adapter boundary; never allow IEEE-754 floats inside core services.
