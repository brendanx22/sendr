# SendR — Product Requirements Document

**Version:** 3.0 (Merged)
**Status:** MVP Definition
**Owner:** Fortune (Flutter/iOS + Backend), Collaborator (Android)

> **Architecture & Corridor Alignment Note (Updated 2026-12-28):**  
> While this historical PRD originally drafted a US (`USD`) → Nigeria corridor on Firebase + USDC/Base, the active implementation targets **United Kingdom (`GBP`) → Nigeria (`NGN`)** backed by a **Node.js + TypeScript + Express + PostgreSQL + Prisma** modular monolith in `backend/` (see [architecture_and_integration.md](architecture_and_integration.md)). Both frontend and backend currently operate strictly in **pre-launch simulation mode** with no live money movement or USDC settlement enabled.

---

## 1. Overview

### 1.1 Problem Statement

Diaspora senders remitting money from the US to Nigeria face two compounding problems with existing bank and legacy remittance channels:

1. **Speed:** Bank-to-bank transfers routed through correspondent banking take 2–5 days to settle, driven by multi-hop intermediary chains, compliance holds, and weekend/holiday processing gaps. Even newer competitors that are faster don't treat recurring transfers as a first-class feature.
2. **Rate & fee opacity:** Official/bank-channel exchange rates are consistently worse than true market value, and fees (5–8% via Western Union/bank wires) aren't always transparent upfront — even after CBN's 2023–2024 FX unification narrowed the official/parallel market gap.

Both problems erode trust and value for a sender population that is highly rate-sensitive and sends money on a recurring, relationship-driven basis (supporting family, not one-off transactions).

### 1.2 Solution Summary

SendR is a mobile remittance app that uses a stablecoin (USDC) settlement rail on the backend to move money from diaspora senders (US-based initially) to recipients in Nigeria in minutes rather than days, at a rate closer to true market value than official bank rates. The stablecoin infrastructure is entirely invisible to both sender and recipient — the product experience is "send dollars, they receive naira," with no crypto literacy required.

**Core philosophy:** Stablecoins are the invisible settlement rail, not a user-facing feature. Users never see, touch, or think about crypto. If asked "why not just use a crypto wallet directly?" — the answer is that recipients want NGN in their bank account, not USDC in a wallet they don't know how to use. The abstraction *is* the product.

**Tagline:** SEND MONEY, NOT TIME.

### 1.3 Target Personas

| Persona | Description | Core Need |
|---|---|---|
| **The Provider** | US-based Nigerian diaspora, sends money home monthly (rent, school fees, family support) | Reliable recurring transfers, doesn't want to repeat manual steps every month |
| **The Responder** | US-based, sends money reactively (emergencies, one-off requests) | Speed — money needs to land fast, today |
| **The Recipient** | Nigeria-based, receives funds into their bank account | Not an app user in MVP — receives funds passively, needs them to arrive correctly and without confusion |

### 1.4 Goals & Non-Goals

**Goals (MVP):**
- Sender completes KYC, funds a transfer, and funds land in a Nigerian bank account in minutes.
- Offer a visibly better exchange rate than bank/Western Union channels, with transparent comparison.
- Support recurring/scheduled transfers as a core, designed-for feature.
- Keep all crypto infrastructure backend-only; no user-facing crypto UI, wallets, or terminology.

**Non-Goals (MVP):**
- No recipient-facing app or account.
- No self-custody or user-controlled wallets.
- No multi-corridor support beyond Nigeria at launch.
- No DeFi, staking, or yield features — SendR is not a crypto investment product.
- No card-based recurring funding at launch (fee erosion risk — see Open Questions).

---

## 2. Success Metrics

| Metric | Target (MVP / first 90 days post-launch) |
|---|---|
| Median time from send to recipient payout | < 30 minutes |
| Effective FX rate vs. official bank rate | 5–10%+ better, measured against daily CBN reference rate |
| Sender KYC completion rate | > 70% of started onboarding flows |
| First-transfer-to-second-transfer conversion | > 40% within 30 days |
| Recurring transfer adoption | > 25% of active senders set up at least one recurring transfer |
| Transfer failure/reversal rate | < 1% |
| % of transfers completed without manual intervention/support ticket | High — proxy for pipeline reliability |
| Rate transparency | Zero discrepancy between quoted rate and settled rate |

---

## 3. How It Works

### 3.1 User-Facing Flow (Summary)

1. User signs up and completes identity verification (KYC).
2. User links a US funding source (bank account or card) and tops up their SendR wallet balance.
3. User sends to a Nigerian recipient — enters an amount, sees the exact NGN rate and fee upfront, confirms.
4. Recipient receives NGN in their Nigerian bank account, typically within minutes.
5. User can optionally set up a recurring send and it runs automatically going forward.

### 3.2 Behind the Scenes (Settlement Flow)

1. User's USD top-up is processed via Stripe/Plaid/Dwolla and lands in a US-regulated account.
2. Backend converts USD to USDC via Circle or Bridge.xyz — invisible to the user.
3. USDC settles on-chain (Base network) — near-instant, low-cost vs. correspondent banking wires.
4. On the Nigeria side, USDC is converted to NGN via Yellow Card and disbursed to the recipient's bank account via the Paystack Transfer API (NIBSS instant payment rail underneath).
5. All signing, key management, and blockchain calls happen server-side inside Firebase Cloud Functions. The mobile app never holds a private key or makes a direct blockchain call.
6. Full audit trail logged per transaction (on-ramp confirmation, chain transaction ID, off-ramp confirmation, disbursement confirmation) for compliance and reconciliation.

---

## 4. Detailed User Flows

### 4.1 Sender Onboarding & KYC
1. Download app → Sign up (email/phone via Firebase Auth)
2. Enter personal details (name, DOB, address)
3. Upload ID + selfie for verification (Smile Identity / Dojah)
4. KYC status: instant approval for low-risk profiles; manual review queue for edge cases; push notification on completion
5. Land on empty-state home dashboard, prompted to fund wallet

**Design consideration — tiered KYC:** Consider allowing a first small transfer (e.g., under $200) with lighter verification (ID only, no selfie) to reduce onboarding drop-off, then require full verification before larger transfers or recurring setup. This is a compliance-sensitive decision and needs explicit legal sign-off before build — it directly affects the compliance architecture, not just UX.

### 4.2 Funding the Wallet
1. Tap "Add Money"
2. Link bank account (Plaid) or debit card (Stripe)
3. Enter top-up amount
4. Confirm → funds processed → wallet balance updates
5. Push notification confirming successful top-up

### 4.3 Sending Money (One-Off)
1. Tap "Send"
2. Add or select a recipient (name, Nigerian bank, account number — validated via Paystack / NUBAN format check, name-match verification via NIBSS where available)
3. Enter USD amount
4. See real-time NGN conversion rate + fee breakdown upfront, plus a side-by-side comparison ("what Western Union/your bank would charge") — sourced from SendR's actual liquidity partner rate, not a generic market reference API, since the settlement rate is what actually matters
5. Confirm send
6. Transaction status updates in real time: Processing → Converting → Disbursing → Completed
7. Push notification to sender on completion; SMS/notification path for recipient (post-MVP consideration, flagged for fraud-confusion mitigation — see Risk Register)

### 4.4 Setting Up a Recurring Transfer
1. From a completed or new transfer, tap "Make this recurring"
2. Choose frequency (weekly/monthly) and day
3. Set amount (fixed — MVP scope; "top-up to X" model deferred)
4. Confirm → recurring schedule created
5. User can view, pause, edit, or cancel recurring transfers from a dedicated screen
6. **Rate handling:** the rate is locked at the moment each scheduled transfer actually executes, not at scheduling time. No rate is ever "guaranteed" ahead of the real transaction — this needs to be communicated clearly to the sender to avoid FX-exposure complaints.
7. Failed recurring transfers (insufficient balance, expired funding source) trigger a retry flow and sender notification — never a silent failure.

### 4.5 Transaction History
1. Chronological list of all transfers (one-off + recurring instances)
2. Each entry shows: recipient, amount sent, amount received, rate applied, fee, timestamp, status
3. Tap into any transaction for full detail + receipt

---

## 5. Feature Prioritization (MVP Scope)

| Feature | Priority | Notes |
|---|---|---|
| KYC onboarding (with tiered-limit decision resolved) | P0 | Blocking — required before any money movement |
| Wallet top-up (US funding) | P0 | Core funding loop |
| One-off send to Nigeria | P0 | Core value proposition |
| Real-time rate + fee transparency (liquidity-partner rate, not reference API) | P0 | Key differentiator vs. competitors |
| Transaction history | P0 | Trust and record-keeping |
| Recurring transfers (with execution-time rate lock) | P0 | Core differentiator — not a v2 feature |
| Push notifications (status updates) | P1 | Important for trust, not launch-blocking |
| Multiple recipients / saved beneficiaries | P1 | Quality-of-life, expected but not launch-blocking |
| Recipient SMS/notification on incoming deposit | P1 | Fraud-confusion mitigation — see Risk Register |
| In-app support/chat | P2 | Post-MVP |
| Multi-currency corridors beyond NGN | P2 | Post-MVP expansion |

---

## 6. Technical Architecture

### 6.1 Mobile
- **Flutter** — single codebase for iOS and Android
- **Riverpod** — state management
- **go_router** — navigation
- Typography: Plus Jakarta Sans

### 6.2 Backend
- **Firebase Cloud Functions** (Node.js + TypeScript) — serverless backend logic
- **Firebase Authentication** — signup, login, session management
- **Firestore** — users, balances, transactions, recurring schedules
- **Firebase Cloud Messaging (FCM)** — push notifications
- **Firebase App Check** — protects Cloud Functions from unauthorized clients

*Decision note: NestJS was considered and rejected for MVP. NestJS solves the problem of enforcing structure across large teams on sprawling codebases — a problem SendR doesn't have at 2 engineers. Firebase Cloud Functions trades architectural rigidity for zero infrastructure overhead, which is the right trade at this stage. Revisit trigger: 3rd+ backend engineer joining, function count becoming unmanageable, or the multi-hop settlement chain (on-ramp → chain → off-ramp → disbursement) outgrowing what Cloud Functions can cleanly orchestrate.*

### 6.3 Blockchain / Stablecoin Layer
- **viem** — TypeScript library for blockchain interaction, called server-side from Cloud Functions only
- **Circle** or **Bridge.xyz** — USD ⇄ USDC on-ramp/off-ramp
- **Base** — settlement network (low fees, fast finality)
- **Custody model — open question:** does SendR hold USDC even momentarily during settlement, or does it pass through a partner's custody at all times? This determines what money transmitter / custody licensing is triggered and must be resolved with legal counsel before build (see Section 7).

### 6.4 Fiat Rails — US Side (Funding)
- **Plaid** — bank account linking/verification
- **Stripe** / **Dwolla** — moving USD from linked source into SendR
- *Note: card processing fees (~2.5–3%) could erode the rate advantage vs. ACH/bank funding — worth modeling into unit economics before prioritizing card funding at launch.*

### 6.5 Fiat Rails — Nigeria Side (Payout)
- **Yellow Card** — USDC → NGN conversion (OTC desk / licensed PSP)
- **Paystack Transfer API** — NGN disbursement to recipient bank accounts (NIBSS instant payment rail underneath)

### 6.6 Identity/Compliance
- **Smile Identity** or **Dojah** — BVN/NIN verification, ID verification, liveness/selfie check
- Sanctions/PEP screening integrated into KYC provider flow

### 6.7 Infrastructure/Ops
- **Sentry** — error monitoring (frontend + backend)
- **Resend** — transactional email
- **GitHub Actions** — CI/CD

---

## 7. Compliance & Regulatory Considerations

*Not exhaustive — requires fintech/crypto-specialized legal counsel review before build. This section exists to surface the questions that need answers, not to answer them.*

- **US side:** Money transmitter licensing (state-by-state, or partnership with a licensed program manager/BaaS provider to operate under their license initially); BSA/AML program; OFAC screening; KYC/CIP requirements.
- **Nigeria side:** CBN and SEC positions on crypto-linked payment flows have shifted over time — the off-ramp partner's licensing status (PSP license vs. crypto-specific licensing) needs direct legal confirmation given the evolving regulatory environment.
- **Custody model determines licensing path.** This is the single highest-leverage open question in this document — resolve before finalizing on-ramp/off-ramp partners.
- **Transaction monitoring:** required for AML compliance — flagging structuring, high-risk recipients, unusual patterns.
- **Data privacy:** ID documents and KYC data require secure storage compliant with applicable data protection regulations in both jurisdictions.

**Recommendation:** Engage legal counsel before finalizing on-ramp/off-ramp partners — the custody model chosen directly determines licensing obligations and timeline to legally operate.

---

## 8. Competitive Positioning

| | SendR | Lemfi | Taptap Send | Sendwave | Western Union |
|---|---|---|---|---|---|
| Speed | Minutes (stablecoin rail) | Minutes | Minutes | Minutes | Days (bank) / instant (cash pickup) |
| Rate transparency | Explicit bank/WU comparison | Rate shown | Rate shown | Rate shown | Often opaque |
| Recurring transfers | First-class feature | Not emphasized | Not emphasized | Not emphasized | Not available |
| Rail | Stablecoin (USDC) | Bank/local rails | Bank/local rails | Bank/local rails | Legacy correspondent banking |
| Corridor expansion cost | Low (add off-ramp partner) | Higher (new banking relationships per market) | Higher | Higher | N/A (established) |

**Primary differentiation:** Recurring transfers as a core, designed-for feature (matching actual diaspora sending behavior) combined with genuine rate transparency and a corridor-agnostic settlement architecture. Speed alone is parity with top competitors, not a standalone advantage.

---

## 9. Testing & CI Strategy

For a fintech MVP, testing effort is prioritized by *consequence of failure*, not blanket coverage.

**Must have unit tests (non-negotiable):**
- Balance calculation logic (top-up, send, fee deduction)
- Currency conversion logic (USD → USDC → NGN)
- Transaction state machine (pending → processing → completed/failed)
- Recurring transfer scheduling logic, including execution-time rate lock

**Must have integration tests:**
- Cloud Function → Circle/Bridge.xyz (rollback on failed conversion)
- Cloud Function → Paystack (safe retry, no double-payout)
- Stripe/Plaid webhook handlers (must tolerate async, out-of-order delivery)

**Lower priority for MVP:**
- Flutter widget/UI tests, animation tests — bugs here are bad reviews, not lost money

**CI pipeline (GitHub Actions):**
- Run Flutter unit tests + Cloud Functions unit tests on every PR
- Block merge to `main` on test failure
- Staging Firebase project (`sendr-staging`) wired to sandbox keys (Stripe, Plaid, Paystack, Circle) so money-movement logic is never tested against production

**Key design pattern — idempotency keys:** Every money-moving Cloud Function must be idempotent. A duplicated webhook delivery or a double-tapped "send" button must never result in a duplicate transaction. This is a foundational design constraint, not a nice-to-have — retrofitting idempotency after real transaction history exists is significantly more painful than building it in from the start.

---

## 10. Risk Register

| Risk | Impact | Mitigation |
|---|---|---|
| Custody model triggers unexpected licensing requirement | Could block legal operation entirely | Resolve custody question with legal counsel before finalizing on-ramp/off-ramp partners |
| Stablecoin conversion failure mid-transaction | Funds stuck between rails | Idempotent functions + automated rollback/refund logic |
| KYC provider downtime/rejection errors | Onboarding blocked | Fallback provider path (Smile Identity + Dojah as backup) |
| Regulatory scrutiny on stablecoin rail (either jurisdiction) | Compliance/legal exposure | Rail is invisible to user; maintain full audit trail of every conversion; ongoing legal monitoring of CBN/SEC stance |
| Duplicate transaction from webhook retry | Double-charge or double-payout | Idempotency keys on all money-moving functions |
| Card funding fees erode rate advantage | Margin compression, undermines core differentiator | Model unit economics before prioritizing card funding; favor ACH/bank funding at launch |
| Recipient confusion/fraud concern on unfamiliar deposit | Recipient distrust, support burden | Clear bank memo/SMS messaging on incoming deposits (P1 feature) |
| Firebase Cloud Functions outgrowing team's ability to manage complexity | Backend maintainability | Revisit backend architecture once team/codebase scales (see Section 6.2 decision note) |

---

## 11. Out of Scope for MVP (Future Roadmap Candidates)

- Recipient-facing app/account
- Multi-corridor expansion (Ghana, Kenya, other African markets)
- Multi-stablecoin or multi-chain flexibility
- In-app bill pay or direct merchant payments for recipients
- Rate-lock/hedging products for senders
- Referral/group-sending features (multiple family members contributing to one recipient)

---

## 12. Open Questions

- **Custody model** — does SendR hold USDC even momentarily, and what licensing does that trigger? *(highest priority — blocks partner selection)*
- Tiered KYC threshold — needs a defined dollar limit and legal sign-off
- Fixed-amount vs. "top-up to X" model for recurring transfers — MVP assumes fixed amount
- Card funding fee impact on margins — needs unit-economics modeling before launch prioritization
- Recipient-side notification (SMS/WhatsApp) — deferred to post-MVP but flagged as fraud-confusion mitigation
- Multi-currency corridor expansion beyond NGN — not in MVP scope

---

## 13. Appendix: Glossary

- **USDC:** USD-pegged stablecoin used as the settlement rail.
- **On-ramp:** Conversion of fiat (USD) into stablecoin.
- **Off-ramp:** Conversion of stablecoin into fiat (NGN) for disbursement.
- **NIBSS:** Nigeria Inter-Bank Settlement System, used for instant bank-to-bank payments in Nigeria.
- **NUBAN:** Nigerian Uniform Bank Account Number format.
- **PSP:** Payment Service Provider.
- **MSB:** Money Services Business (US regulatory classification).
