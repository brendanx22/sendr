# SendR — Build Feature List

**Source of truth:** `doc/SendR_PRD-merged.md` (v3.0, MVP definition)
**Last updated:** 2026-10-24

Feature list derived from the merged PRD. If scope changes in the PRD, update this file.

---

## P0 — Launch-Blocking (MVP Core)

### 1. Sender Onboarding & KYC (P0 — blocks all money movement)
- [ ] Sign up / login via Firebase Auth (email or phone)
- [ ] Personal details entry: name, DOB, address
- [ ] ID document + selfie upload; verification via Smile Identity or Dojah (BVN/NIN, ID verification, liveness check)
- [ ] Sanctions/PEP screening integrated into the KYC provider flow
- [ ] KYC status handling: instant approval for low-risk profiles, manual review queue for edge cases, push notification on completion
- [ ] Empty-state home dashboard prompting wallet funding after approval

### 2. Wallet Top-Up — US Funding (P0)
- [ ] "Add Money" flow from home dashboard
- [ ] Link bank account via Plaid; link debit card via Stripe
- [ ] Enter top-up amount → confirm → process → wallet balance updates
- [ ] Push notification confirming successful top-up
- [ ] Launch favors ACH/bank funding; card funding prioritized only after unit-economics modeling (2.5–3% fee erosion risk vs. rate advantage)

### 3. One-Off Send to Nigeria (P0 — core value proposition)
- [ ] Add or select a recipient: name, Nigerian bank, account number
- [ ] Recipient account validation: NUBAN format check (Paystack) + name-match verification via NIBSS where available
- [ ] USD amount entry
- [ ] Real-time NGN conversion rate + full fee breakdown shown **before** confirmation; rate sourced from the actual liquidity partner rate — not a generic market reference API (the settlement rate is what matters)
- [ ] Side-by-side comparison: "what Western Union / your bank would charge"
- [ ] Zero discrepancy between quoted rate and settled rate (trust metric)
- [ ] Confirm send → real-time status updates: Processing → Converting → Disbursing → Completed

### 4. Recurring Transfers (P0 — primary differentiator, not a v2 feature)
- [ ] "Make this recurring" from a completed or new transfer
- [ ] Frequency: weekly / monthly + day selection
- [ ] Fixed amount only in MVP ("top-up to X" model deferred)
- [ ] Dedicated management screen: view, pause, edit, cancel recurring transfers
- [ ] Rate is locked at the moment each scheduled transfer **executes**, never at scheduling time — no rate guaranteed ahead of the real transaction; communicate this clearly to the sender
- [ ] Failed runs (insufficient balance, expired funding source) trigger retry flow + sender notification — never a silent failure

### 5. Transaction History (P0)
- [ ] Chronological list of all transfers (one-off + recurring instances)
- [ ] Each entry shows: recipient, amount sent, amount received, rate applied, fee, timestamp, status
- [ ] Tap into any transaction for full detail + receipt

### 6. Settlement Pipeline (P0 backend infrastructure — invisible to users)
- [ ] USD → USDC on-ramp via Circle or Bridge.xyz
- [ ] USDC settlement on Base network (low fees, fast finality)
- [ ] USDC → NGN via Yellow Card (OTC desk / licensed PSP)
- [ ] NGN disbursement via Paystack Transfer API (NIBSS instant payment rail underneath)
- [ ] All signing, key management, and blockchain calls (viem) server-side inside Firebase Cloud Functions — the app never holds a private key or makes a direct blockchain call
- [ ] **Idempotency keys on every money-moving Cloud Function** — duplicate webhook delivery or double-tapped send must never create a duplicate transaction (foundational constraint, not a nice-to-have)
- [ ] Automated rollback/refund logic on failed mid-transaction conversion
- [ ] Full audit trail per transaction: on-ramp confirmation, chain transaction ID, off-ramp confirmation, disbursement confirmation

### 7. Transaction State Machine (P0 backend)
- [ ] Define and enforce the transaction state machine (pending → processing → converting → disbursing → completed/failed) with safe retries and no double-payout

### 8. Cross-Cutting Engineering Requirements (P0)
- [ ] Firestore data model: users, balances, transactions, recurring schedules
- [ ] Firebase App Check protecting Cloud Functions from unauthorized clients
- [ ] Stripe/Plaid webhook handlers tolerant of async, out-of-order delivery
- [ ] Unit tests (non-negotiable): balance calculation (top-up/send/fee deduction), currency conversion (USD → USDC → NGN), transaction state machine, recurring scheduling incl. execution-time rate lock
- [ ] Integration tests: Cloud Function → Circle/Bridge.xyz (rollback on failed conversion), Cloud Function → Paystack (safe retry, no double-payout), Stripe/Plaid webhooks
- [ ] Widget/UI tests are **low priority** for MVP (bugs there = bad reviews, not lost money)
- [ ] GitHub Actions CI: Flutter + Cloud Functions tests on every PR, block merge to `main` on failure
- [ ] Staging Firebase project (`sendr-staging`) wired to sandbox keys — money-movement logic never tested against production

---

## P1 — Post-Launch, Pre-Scale (not launch-blocking)

- [ ] Push notifications for transfer status updates, top-ups, and KYC completion (trust driver; not blocking launch)
- [ ] Multiple recipients / saved beneficiaries (quality-of-life)
- [ ] Recipient-facing notification of incoming deposit (SMS + clear bank memo — fraud-confusion mitigation)
  > ⚠️ **PRD conflict to resolve:** listed as P1 in PRD §5, but deferred to post-MVP in PRD §12. Resolve before building.

---

## P2 / Post-MVP

- In-app support / chat
- Multi-currency corridors beyond Nigeria (add off-ramp partner — corridor expansion is cheap by design)

---

## Explicitly Out of Scope (do not build)

- Recipient-facing app or account
- Self-custody / user-controlled wallets — and no user-facing crypto UI, wallets, or terminology
- Multi-corridor support at launch (Nigeria only)
- DeFi, staking, yield features
- Card-based recurring funding
- Multi-stablecoin / multi-chain flexibility
- In-app bill pay or direct merchant payments for recipients
- Rate-lock / hedging products; rates are never guaranteed ahead of execution
- Referral / group-sending features

---

## Pre-Build Blockers (Open Questions — resolve before/parallel to build)

| Question | Why it blocks |
|---|---|
| Custody model — does SendR hold USDC even momentarily? | Highest-leverage question; determines money-transmitter/custody licensing; blocks partner selection |
| Tiered KYC threshold (e.g., <$200 lighter verification) | Compliance-sensitive; needs a dollar limit + legal sign-off; affects compliance architecture, not just UX |
| Card funding unit economics | Fee erosion could undermine the rate advantage; model margins before prioritizing at launch |
| Recipient notification channel (SMS/WhatsApp) | Fraud-confusion mitigation; PRD is self-conflicting (P1 vs. post-MVP) |
