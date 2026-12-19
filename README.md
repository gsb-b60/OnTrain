# OnTrain - Personal Trainer Booking App

OnTrain connects fitness enthusiasts with certified Personal Trainers (PTs). Clients discover trainers, book sessions, review them and manage their schedule; PTs manage their sessions, earnings and payouts. The app is built with Flutter and backed by Supabase.

## Features

### For clients

- **Browse trainers**: search by name and filter by specialty, gender, experience, age range and rating.
- **Book sessions**: pick a service package and an available time slot from the trainer's calendar.
- **Manage schedule**: view upcoming, completed, cancelled, disputed and no-show sessions; cancel with the configured fee policy.
- **Favorites**: save trainers, keep them across restarts, and manage them from the Favorite entry on Home or Profile.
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

### Repository hygiene

Never commit real credentials, `.env` files, local seed SQL or signing keys. Test-account seed SQL is a tracked template; copy it to the gitignored local file before filling in a throwaway password:

```bash
cp docs/database/db-test-accounts.local.sql.example \
   docs/database/db-test-accounts.local.sql
```

Run the repository guard locally (CI runs it too):

```bash
dart run tool/hygiene/check_repo_hygiene.dart
```

It fails when tracked files contain credentials or test passwords, design PDFs, build output, local env/seed/signing files, or when `.gitignore` stops covering them.

### Analyze, format and build

```bash
flutter analyze
dart format .
flutter build apk --release
flutter build appbundle --release
flutter build web --release
```

### Release builds and signing

The application ID / bundle ID is `com.gsb.ontrain` on Android, iOS, macOS and Linux. Android release builds read the upload key from `android/key.properties`. Generate a key (random 32-character password, written only to the gitignored `key.properties`):

```bash
dart run tool/release/create_upload_keystore.dart

flutter build appbundle --release --dart-define-from-file=.env

dart run tool/release/verify_release_signature.dart \
  build/app/outputs/bundle/release/app-release.aab
```

`create_upload_keystore.dart` writes `android/upload-keystore.jks` (RSA 2048, alias `upload`) and `android/key.properties`, refuses to overwrite existing key material, and checks that both paths are gitignored before writing. It passes passwords to keytool through environment variables, never on the command line. You can still create the key manually from `android/key.properties.example`; keep `upload-keystore.jks` and its passwords out of git and back them up somewhere safe — losing the upload key blocks updates to an existing Play listing.

`storeFile` in `key.properties` is resolved relative to `android/` unless it is an absolute path. `verify_release_signature.dart` compares the certificate SHA-256 of a built `.apk` (via `apksigner`, falling back to `keytool`) or `.aab` with the upload key and exits non-zero when the artifact was signed with another key.

When `android/key.properties` is missing, Gradle falls back to the debug keystore and prints a warning, so local and CI builds still work; an artifact signed that way cannot be uploaded to Google Play. iOS builds additionally need a development team selected in Xcode; the bundle ID is already `com.gsb.ontrain`.

CI runs the repository hygiene check, the analyzer (errors only), the test suite with coverage, a Postgres migration/function test, and Android/web builds. See [`.github/workflows/ci.yml`](.github/workflows/ci.yml) and [`.github/workflows/e2e.yml`](.github/workflows/e2e.yml). Builds and E2E tests read `SUPABASE_URL` / `SUPABASE_ANON_KEY` from repository variables; the E2E job is skipped when they are not configured.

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
└── L10n/              # English/Vietnamese ARB catalogs and generated localizations
```

`CLAUDE.md` has the detailed architecture, provider dependency order, Supabase tables/RPCs and coding conventions. [`designPrinciple.md`](designPrinciple.md) describes the visual language.

## Current Status

The app is in active development and the core client and PT flows are functional. Remaining release blockers are tracked in the issue tracker:

- **#7** — application ID is now `com.gsb.ontrain`; release signing reads `android/key.properties`. Generate and back up the upload key with `tool/release/create_upload_keystore.dart` and verify artifacts with `tool/release/verify_release_signature.dart` before publishing (see [Release builds and signing](#release-builds-and-signing))
- **#9** — repository hygiene is guarded by `tool/hygiene/check_repo_hygiene.dart` (credentials, test passwords, PDFs, build output, local env/seed/signing files) and local seed SQL stays untracked; rotate the test-account passwords that were previously committed
- **#13** — initial schema exists only in `docs/live-schema.md`; migrations start at `0013`

Localization is wired through Flutter's generated `AppLocalizations` catalogs. English (`en`) and Vietnamese (`vi`) are supported; screen copy uses `context.l10n`, with source catalogs in `lib/L10n/` and configuration in `l10n.yaml`. Generated Dart localization files are committed so analyzer and CI builds use the same catalog.

---

*OnTrain - Your fitness journey starts with the right trainer.*
