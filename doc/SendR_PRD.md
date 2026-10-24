# Product Requirements Document: SendR

**Version:** 1.0 (MVP)
**Status:** Draft
**Author:** [Your Name]
**Last Updated:** July 9, 2026

---

## 1. Overview

### 1.1 Problem Statement
Diaspora senders remitting money to Nigeria and broader Africa face two compounding problems with existing bank and legacy remittance channels:

1. **Speed:** Bank-to-bank transfers routed through correspondent banking take 2-5 days to settle, driven by multi-hop intermediary chains, compliance holds, and weekend/holiday processing gaps.
2. **Rate:** Official/bank-channel exchange rates are consistently worse than parallel market rates, meaning recipients receive fewer naira per dollar than the true market value of the transfer — even after CBN's 2023-2024 FX unification narrowed this gap.

Both problems erode trust and value for a sender population that is highly rate-sensitive and sends money on a recurring, relationship-driven basis (supporting family, not one-off transactions).

### 1.2 Solution Summary
SendR is a mobile remittance app that uses a stablecoin (USDT) settlement rail on the backend to move money from diaspora senders (US-based initially) to recipients in Nigeria in minutes rather than days, while passing through exchange rates closer to parallel market value than official bank rates. The stablecoin infrastructure is entirely invisible to both sender and recipient — the product experience is "send dollars, they receive naira," with no crypto literacy required.

### 1.3 Target Users
- **Primary (Sender):** Nigerian diaspora in the US supporting family back home — frequent, recurring senders (monthly support for parents, siblings, extended family).
- **Secondary (Recipient):** Family/dependents in Nigeria receiving funds into a bank account or mobile money wallet. Recipients are not app users in the MVP — they receive funds passively.

### 1.4 Goals & Non-Goals

**Goals (MVP):**
- Enable a sender to complete KYC, fund a transfer, and have funds land in a Nigerian bank account or mobile money wallet in minutes.
- Offer a visibly better exchange rate than bank/Western Union channels, with transparent side-by-side comparison.
- Support recurring/scheduled transfers.
- Keep all crypto infrastructure backend-only; no user-facing crypto UI, wallets, or terminology.

**Non-Goals (MVP):**
- No recipient-facing app or account.
- No self-custody or user-controlled wallets.
- No multi-corridor support beyond Nigeria at launch.
- No card-based recurring funding at launch (see Open Questions).
- No DeFi, staking, or yield features — SendR is not a crypto investment product.

---

## 2. Success Metrics

| Metric | Target (MVP / first 90 days post-launch) |
|---|---|
| Median time from send to recipient payout | < 30 minutes |
| Effective FX rate vs. official bank rate | 5-10%+ better, measured against daily CBN reference rate |
| Sender KYC completion rate | > 70% of started onboarding flows |
| First-transfer-to-second-transfer conversion | > 40% within 30 days |
| Recurring transfer adoption | > 25% of active senders set up at least one recurring transfer |
| Transfer failure/reversal rate | < 1% |

---

## 3. User Flows

### 3.1 Sender Onboarding
1. Download app, create account (email/phone + password or SSO).
2. Identity verification (KYC): government-issued ID upload + selfie liveness check, name/address/DOB collection.
3. Link funding source: debit card or bank account (via Plaid or equivalent aggregator).
4. KYC status: instant approval for low-risk profiles; manual review queue for edge cases.
5. (Optional at this stage, or deferred) Add recipient details.

**Design consideration:** Support tiered KYC — allow a first small transfer (e.g., under $200) with lighter verification (ID only, no selfie) to reduce onboarding drop-off, then require full verification before larger transfers or recurring setup. This should be a product decision made explicit before build, as it affects compliance architecture.

### 3.2 Send Flow
1. Sender enters amount in USD (or selects "recipient receives exactly ___ NGN").
2. App displays:
   - Live exchange rate (USD→NGN)
   - Amount recipient will receive in NGN
   - Fee (flat and/or percentage, shown explicitly)
   - Side-by-side comparison: "What Western Union/your bank would charge for this transfer" vs. SendR's total cost
   - Estimated delivery time
3. Sender selects or confirms recipient (bank account or mobile money wallet — Nigerian bank name, account number, verified via name-match where possible).
4. Sender confirms funding source and authorizes the transfer.
5. Confirmation screen + push notification when funds are sent, and again when funds land.

### 3.3 Backend Settlement Flow (not user-visible)
1. Sender's USD is charged via card or debited via bank/ACH.
2. USD is converted to USDT via on-ramp partner/liquidity provider.
3. USDT settles cross-border (near-instant, blockchain settlement).
4. USDT is converted to NGN via off-ramp/liquidity partner (OTC desk or licensed PSP).
5. NGN is disbursed to recipient's bank account (via NIBSS instant payment or partner PSP rails) or mobile money wallet.
6. Reconciliation and settlement confirmation logged; sender and (optionally) recipient notified.

### 3.4 Recurring Transfers
1. From the send flow or a dedicated "Recurring" tab, sender sets up a scheduled transfer: amount, recipient, frequency (weekly/monthly), start date.
2. Sender can view, pause, edit, or cancel any recurring transfer.
3. Before each scheduled execution, app locks in a rate snapshot at time of send (not weeks in advance) to avoid FX exposure complaints — no rate is "guaranteed" ahead of the actual transaction.
4. Failed recurring transfers (e.g., insufficient funds, expired card) trigger a retry flow and sender notification, not silent failure.

### 3.5 Fee & Rate Transparency
- Every send flow shows a real-time comparison table: SendR rate/fee vs. Western Union vs. bank wire vs. (optionally) parallel/aboki market rate, sourced and displayed with a clear "as of [timestamp]" disclaimer.
- No hidden markup in the exchange rate — the rate shown is the rate applied, full stop.

---

## 4. Feature Requirements (MVP Scope)

### 4.1 Sender Onboarding & KYC
- ID verification via third-party KYC provider (e.g., Persona, Onfido, or Alloy)
- Liveness/selfie check
- Bank account linking via Plaid (ACH) and/or card linking via Stripe/similar
- Tiered KYC limits (see 3.1)
- Sanctions/PEP screening integrated into KYC provider

### 4.2 Send Flow
- Real-time FX rate feed (own liquidity partner rate, not a generic market API, since actual settlement rate matters more than a reference rate)
- Fee calculator and comparison engine (bank/WU reference rates need to be sourced/maintained)
- Recipient management: add, edit, save recipients; Nigerian bank account validation (NUBAN format check + name-match verification via NIBSS or partner API where available)
- Transfer confirmation, receipt, and status tracking (sent → processing → delivered)

### 4.3 Stablecoin Settlement Rail (Backend)
- USD→USDT on-ramp integration (licensed MSB/partner — e.g., a regulated on-ramp provider)
- Cross-border USDT movement (custodial wallet infrastructure, transaction monitoring)
- USDT→NGN off-ramp integration with Nigerian OTC desk or licensed PSP
- NGN disbursement to bank account (NIBSS instant payment rail) or mobile money wallet
- Full audit trail per transaction (on-ramp, chain transaction ID, off-ramp, disbursement confirmation) for compliance and reconciliation

### 4.4 Recurring Transfers
- Scheduling engine (frequency, amount, recipient)
- Pre-send validation (funding source still valid, recipient still valid)
- Pause/edit/cancel controls
- Failure handling and retry logic with sender notification

### 4.5 Transparency & Trust Features
- Fee/rate comparison widget (persistent across send flow)
- Transaction history with full breakdown (amount sent, fee, rate applied, amount received, timestamp)
- Support access (chat/help center) reachable from every screen

### 4.6 Notifications
- Push/SMS/email at: transfer initiated, funds sent, funds delivered, recurring transfer upcoming, recurring transfer failed

---

## 5. Technical Architecture (High-Level)

```
Sender App (iOS/Android)
   │
   ▼
[Funding Layer] — Card processor / ACH via Plaid
   │
   ▼
[On-Ramp Partner] — USD → USDT (licensed MSB)
   │
   ▼
[Settlement Layer] — USDT transfer (custodial wallet, chain of choice — e.g., Tron or Ethereum L2 for low fees)
   │
   ▼
[Off-Ramp Partner] — USDT → NGN (Nigerian OTC desk / licensed PSP)
   │
   ▼
[Disbursement Layer] — NIBSS instant payment → recipient bank account
                     — or Mobile Money API → recipient wallet
```

**Key infrastructure decisions requiring resolution before build:**
- Which blockchain network for USDT settlement (fees, speed, off-ramp partner compatibility — Tron is common for low-fee USDT transfers, but off-ramp partner support should drive this decision)
- On-ramp partner selection (licensed MSB compliant with US money transmitter requirements)
- Off-ramp partner selection (Nigerian OTC desk vs. licensed PSP — affects rate quality, compliance posture, and reliability)
- Custody model: does SendR hold USDT even momentarily, and what licensing does that trigger

---

## 6. Compliance & Regulatory Considerations

*(Not exhaustive — requires legal counsel review before build.)*

- **US side:** Money transmitter licensing (state-by-state, or partnership with a licensed program manager/BaaS provider to operate under their license initially), BSA/AML program, OFAC screening, KYC/CIP requirements.
- **Nigeria side:** CBN and SEC positions on crypto-linked payment flows have shifted over time; off-ramp partner's licensing status (PSP license, or crypto-specific licensing) needs direct legal confirmation given the evolving regulatory environment.
- **Transaction monitoring:** Required for AML compliance — flagging structuring, high-risk recipients, unusual patterns.
- **Data privacy:** ID documents and KYC data require secure storage and handling compliant with applicable data protection regulations in both jurisdictions.

**Recommendation:** Engage fintech/crypto-specialized legal counsel before finalizing on-ramp/off-ramp partners, as the custody model chosen directly determines licensing obligations.

---

## 7. Competitive Positioning

| | SendR | Lemfi | Taptap Send | Sendwave | Western Union |
|---|---|---|---|---|---|
| Speed | Minutes (stablecoin rail) | Minutes | Minutes | Minutes | Days (bank) / instant (cash pickup) |
| Rate transparency | Explicit bank/WU comparison | Rate shown | Rate shown | Rate shown | Often opaque |
| Recurring transfers | First-class feature | Not emphasized | Not emphasized | Not emphasized | Not available |
| Rail | Stablecoin (USDT) | Bank/local rails | Bank/local rails | Bank/local rails | Legacy correspondent banking |
| Corridor expansion cost | Low (add off-ramp partner) | Higher (new banking relationships per market) | Higher | Higher | N/A (established) |

**Primary differentiation:** Recurring transfers as a core, designed-for feature (matching actual diaspora sending behavior) combined with rate transparency and a corridor-agnostic settlement architecture. Speed alone is parity with top competitors, not a standalone advantage.

---

## 8. Risks & Open Questions

| Risk/Question | Why it matters |
|---|---|
| Who is the USDT off-ramp/liquidity partner? | Determines actual rate quality, reliability, and compliance posture — the single most important vendor decision in this PRD |
| Custody model and licensing path | Determines timeline to legally operate in target states/Nigeria |
| Card funding fee impact on margins | Card processing (~2.5-3%) could erode the rate advantage vs. bank/ACH funding |
| KYC drop-off vs. compliance requirements | Tiered KYC needs a defined threshold and legal sign-off |
| Rate volatility during recurring transfer execution | Need clear sender-facing expectations (rate locked at execution time, not scheduling time) |
| Nigerian regulatory stance on crypto-linked payment flows | Could affect off-ramp partner viability or require restructuring the rail |
| Recipient trust/education | Recipients receiving "unusual" bank deposits from a new sender may need reassurance messaging (SMS/bank memo clarity) to avoid confusion or fraud concerns |

---

## 9. Out of Scope for MVP (Future Roadmap Candidates)
- Recipient-facing app/account
- Multi-corridor expansion (Ghana, Kenya, other African markets)
- Multi-stablecoin or multi-chain flexibility
- In-app bill pay or direct merchant payments for recipients
- Rate-lock/hedging products for senders
- Referral/group-sending features (e.g., multiple family members contributing to one recipient)

---

## 10. Appendix: Glossary
- **USDT:** Tether, a USD-pegged stablecoin used as the settlement rail.
- **On-ramp:** Conversion of fiat (USD) into stablecoin.
- **Off-ramp:** Conversion of stablecoin into fiat (NGN) for disbursement.
- **NIBSS:** Nigeria Inter-Bank Settlement System, used for instant bank-to-bank payments in Nigeria.
- **NUBAN:** Nigerian Uniform Bank Account Number format.
- **PSP:** Payment Service Provider.
- **MSB:** Money Services Business (US regulatory classification).
