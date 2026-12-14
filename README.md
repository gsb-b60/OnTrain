# OnTrain - Personal Trainer Booking App

OnTrain connects fitness enthusiasts with certified Personal Trainers (PTs). Clients discover trainers, book sessions, review them and manage their schedule; PTs manage their sessions, earnings and payouts. The app is built with Flutter and backed by Supabase.

## Features

### For clients

- **Browse trainers**: search by name and filter by specialty, gender, experience, age range and rating.
- **Book sessions**: pick a service package and an available time slot from the trainer's calendar.
- **Manage schedule**: view upcoming, completed, cancelled, disputed and no-show sessions; cancel with the configured fee policy.
- **Favorites**: save trainers and keep them across restarts.
- **Payments**: booked sessions create a held payment record and split the price into platform commission and PT earnings. There is no external payment gateway or payment settings screen yet.
- **Reviews**: rate and review completed sessions.
- **Notifications**: in-app notification list with unread badge and realtime updates, including deep links to bookings, disputes and payouts.
- **Disputes**: open a dispute for a booking and follow its status.
- **Profile management**: update personal information.

### For trainers

- **Session management**: view sessions and their statuses.
- **Earnings and payouts**: track available/pending earnings and request a payout.
- **Trainer details**: view a trainer's headline, bio and experience before choosing a service package.

## Tech Stack

- **Framework**: Flutter 3.35.4 stable / Dart 3.9.2 (`sdk: ^3.9.2`)
- **Backend**: Supabase (Auth, Postgres, Realtime)
- **State management**: `provider` (`ChangeNotifier`)
- **UI**: `table_calendar`, `intl`, Material 3-style components
- **Tests**: `flutter_test`, `mockito`, `integration_test`

## Getting Started

### Prerequisites

- Flutter 3.35.4 stable (Dart 3.9.2) and the toolchain for your target platform
- A Supabase project with the OnTrain schema applied

### Configuration

The app reads its Supabase credentials at build time; no project URL or key is committed. Copy the template and fill in your project values:

```bash
cp .env.example .env
```

`SUPABASE_URL` and `SUPABASE_ANON_KEY` can also be passed with `--dart-define`. A build without both values boots into a setup screen with these instructions. Use the publishable/anon key only — never ship a service-role key.

The full schema is documented in [`docs/live-schema.md`](docs/live-schema.md); a fresh project currently needs that DDL applied manually because the versioned migrations in `supabase/migrations/` start at `0013` (tracked in issue #13). Supporting SQL and integration notes live in [`docs/database/`](docs/database/).

### Install and run

```bash
flutter pub get
flutter run --dart-define-from-file=.env
```

Use `flutter devices` to list available targets and `flutter run -d <device_id> --dart-define-from-file=.env` to pick one.

### Tests

```bash
flutter test                    # unit + widget suite, no Supabase project needed
flutter test test/feature/ptlistpage_filter_test.dart   # one file
flutter test --name "search, specialty and filters combine"   # one test by name
```

End-to-end sign-in tests run on an Android device or emulator:

```bash
flutter test integration_test -d emulator-5554 \
  --dart-define-from-file=.env \
  --dart-define=E2E_EMAIL=<email> --dart-define=E2E_PASSWORD=<password>
```

Without `E2E_EMAIL`/`E2E_PASSWORD` the happy-path case is skipped and the remaining checks still run.

Screenshot tests are local documentation tools (they are intentionally outside `test/` so CI skips them) and write PNGs to `docs/screenshots/`:

```bash
flutter test tool/screenshots/status_chip_screenshots_test.dart
```

### Analyze, format and build

```bash
flutter analyze
dart format .
flutter build apk --release
flutter build web --release
```

CI runs the analyzer (errors only), the test suite with coverage, a Postgres migration/function test, and Android/web builds. See [`.github/workflows/ci.yml`](.github/workflows/ci.yml) and [`.github/workflows/e2e.yml`](.github/workflows/e2e.yml). Builds and E2E tests read `SUPABASE_URL` / `SUPABASE_ANON_KEY` from repository variables; the E2E job is skipped when they are not configured.

## Project Structure

```text
lib/
├── main.dart          # Supabase init, Provider tree, MaterialApp
├── core/              # App colors/sizes, cancellation policy
├── data/              # Domain models and enums
├── model/             # Result<T>, RepoError, ViewState
├── repo/              # Supabase data access (auth, bookings, payments, ...)
├── controller/        # ChangeNotifier state holders
├── feature/           # auth/, book/, PTDisplay/, profile/, specialties/
├── UI/                # Shared widgets (HeaderBar, StatusChip, calendar)
└── L10n/              # ARB files (localization not wired yet)
```

`CLAUDE.md` has the detailed architecture, provider dependency order, Supabase tables/RPCs and coding conventions. [`designPrinciple.md`](designPrinciple.md) describes the visual language.

## Current Status

The app is in active development and the core client and PT flows are functional. Remaining release blockers are tracked in the issue tracker:

- **#7** — placeholder application ID (`com.example.ontrain`) and debug-keystore release signing
- **#9** — repository hygiene is fixed; rotate the test-account passwords that were previously committed
- **#13** — initial schema exists only in `docs/live-schema.md`; migrations start at `0013`

Localization is not wired yet (`lib/L10n/app_en.arb` is empty), and UI strings currently mix English and Vietnamese.

---

*OnTrain - Your fitness journey starts with the right trainer.*
