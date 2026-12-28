# sendr

A new Flutter project.

## Project docs

All project markdown lives in `doc/` (see `doc/rules.md`):

- [Product requirements](doc/SendR_PRD-merged.md) — merged PRD, source of truth for scope
- [Build feature list](doc/features.md) — features derived from the PRD
- [Architecture & backend integration](doc/architecture_and_integration.md) — Node.js/PostgreSQL backend + Flutter API wiring
- [Project rules](doc/rules.md) — documentation conventions

## Running with the SendR Backend (Simulation Mode)

1. Start PostgreSQL and the Node/Express API in `../backend`:
   ```powershell
   cd ..\backend
   docker compose up -d
   npm run prisma:migrate:deploy
   npm run db:seed
   npm run dev
   ```
2. Run Flutter wired to the backend:
   ```powershell
   cd ..\sendr
   flutter run --dart-define=USE_BACKEND_API=true
   ```
   - On Android emulator, `API_BASE_URL` defaults to `http://10.0.2.2:4000/api/v1`.
   - On Windows/Web/iOS simulator, it defaults to `http://localhost:4000/api/v1`.
   - Override anytime with `--dart-define=API_BASE_URL=http://<host>:4000/api/v1`.

*(Running plain `flutter run` or `flutter test` without `--dart-define=USE_BACKEND_API=true` continues to use the standalone offline mock providers.)*

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Onboarding + KYC manual test script

All services are mocked — no backend needed. Run with `flutter run`.

| # | Scenario | Steps | Expected |
|---|----------|-------|----------|
| 1 | Happy path | Sign up → pick United Kingdom → enter OTP `123456` → create PIN (e.g. `482913`) → confirm → skip biometric → fill identity/address/confirm → choose Passport → capture front (+back if required) → selfie → review → submit | Lands on KYC pending, then "You're verified" |
| 2 | Wrong OTP | Enter any code except `123456` | Boxes shake, "That code isn't right. n attempts left." |
| 3 | OTP lockout | Enter wrong code 5 times | Locked state with 30s countdown; even `123456` rejected until it ends |
| 4 | Resend | Wait 30s, tap Resend | Countdown resets; 6th resend shows "Too many requests" |
| 5 | Weak PIN | Try `000000`, `123456`, `121212` | "Choose a PIN that's harder to guess." |
| 6 | PIN mismatch | Create `482913`, confirm `482914` | "PINs don't match", returns to create step |
| 7 | Under-age | DOB making user < 18 (GB minAge) | "You must be 18 or older to use SendR." |
| 8 | Rejected KYC | Last name = `Reject` | Result screen shows rejection reason + Try again |
| 9 | Needs more info | Last name = `More` | Result screen shows "We need a bit more" |
| 10 | Coming-soon country | Tap Nigeria/US/Canada/Ghana | Waitlist bottom sheet with email field |
| 11 | Config-driven UI | Compare GB vs US address/ID options via `/debug/routes` | Labels/fields differ per `CountryConfig` with no code change |
| 12 | Debug routes | Navigate to `/debug/routes` | Jump to any screen |

Notes:
- Mock OTP code: `123456`. Mock KYC resolves ~6s after submit.
- Capture/selfie screens are simulated (no camera plugin yet) — quality-check
  failures appear randomly (~20%) with retake messages.
- Upload failures only occur when `MockKycService.simulateUploadFailures`
  is enabled (debug flag).

## Send money manual test script

The full flow is mocked: amount → recipient → payment → review → PIN/biometric
confirm → processing → result → tracking. Money is integer minor units via
`Money`; corridors/fees/limits come from `core/config/corridors.dart`.

| # | Scenario | Steps | Expected |
|---|----------|-------|----------|
| 1 | Happy path | Home → Send → enter £50 → pick saved recipient (or add one) → choose card → set purpose → Confirm → enter PIN | Processing timeline advances to Paid out; success screen with reference; appears in History |
| 2 | Below minimum | Enter £0.50 on the amount step | Inline "Minimum send is £1.00", Continue disabled |
| 3 | Above daily limit | Enter an amount over the tier's daily limit | "This exceeds your daily limit (… remaining)" |
| 4 | Card decline | Send any amount whose **total to pay** ends in `13` minor units (e.g. tune amount so fee+amount ends 13) | Confirm shows "Your card was declined" with Try again / Change method |
| 5 | Account not found | Add recipient with all-zero account `0000000000` | Inline error "We could not find an account with that number"; cannot save unverified |
| 6 | Payout failure + refund | Send to a recipient whose name contains `Fail` | Transfer fails at payout; refund status completes ~3s later; failure screen explains |
| 7 | Wrong PIN | At confirm, enter wrong PIN 5 times | Shake + attempts; after 5, 30s lockout countdown |
| 8 | Rate expiry | Leave Review open > 10 min (or wait for countdown) | Blocking "rate has expired" sheet → Get new rate refreshes quote |
| 9 | Restart mid-transfer | Submit, then kill the app during processing; reopen → History → tap transfer | Shows the real resumed status, not a stuck spinner |
| 10 | Double tap | Hammer Confirm on the confirm screen | Only one transfer created (idempotency key) |
| 11 | Back navigation | Go back through payment/review steps | State preserved; router redirects to the earliest missing step |
| 12 | Send again | From result/detail, tap Send again | Same recipient preselected, fresh amount/quote/key |
| 13 | Deep link guard | Cold-start app and open `/send/review` directly | Redirected to `/send` (earlier steps required) |

Notes:
- Demo triggers: total ending in `13` = card decline; all-zero account = not
  found; recipient name containing `Fail` = payout failure with refund.
- Every mock call has 400–900ms latency; quotes live 10 minutes.
- Transfers persist in `shared_preferences`, so History survives restarts.
- A "Demo mode" build never moves real money — all services are mocks behind
  Riverpod providers (`data/*_service.dart`).
