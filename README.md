# sendr

A new Flutter project.

## Project docs

All project markdown lives in `doc/` (see `doc/rules.md`):

- [Product requirements](doc/SendR_PRD-merged.md) — merged PRD, source of truth for scope
- [Build feature list](doc/features.md) — features derived from the PRD
- [Project rules](doc/rules.md) — documentation conventions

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
