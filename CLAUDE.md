# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project: OnTrain

Flutter app for booking Personal Trainers (PTs). Clients browse PT profiles, book sessions, pay, review and dispute them; PTs manage their sessions, earnings and payouts. Backend is Supabase (Auth + Postgres + Realtime). State is managed with `provider` (`ChangeNotifier`).

- SDK: Dart `^3.9.2`; CI pins Flutter `3.35.4` stable (`.github/workflows/ci.yml`)
- Active platforms: `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/`
- Default locale: `en` in `MaterialApp`; UI strings and most error messages mix English and Vietnamese
- App ID/bundle: `com.gsb.ontrain` on all platforms; Android release signing reads the gitignored `android/key.properties` (falls back to the debug keystore with a warning when absent, so store uploads need the real key)
- Entry point: `lib/main.dart` reads build-time config, initializes Supabase, then `AuthGateWay` switches between `SignInScreen` and `HomePage` on auth-state changes; a build without Supabase credentials starts on `ConfigErrorScreen`

## Common Commands

```bash
flutter pub get                                   # Install dependencies
flutter run --dart-define-from-file=.env            # Run on the connected device/emulator
flutter test                                      # Unit + widget tests (no Supabase needed)
flutter test test/feature/ptlistpage_filter_test.dart   # One test file
flutter test --name "search, specialty and filters combine"   # One test by name
flutter analyze                                   # Static analysis / lint entry point
dart format .                                     # Format (CI check is advisory today)
flutter build apk --release                       # Android build
flutter build web --release                       # Web build
dart run flutter_launcher_icons                   # Regenerate icons (config in pubspec.yaml)
dart run tool/hygiene/check_repo_hygiene.dart     # Repo hygiene / secret guard (CI runs it too)
```

### Integration and screenshot tests

```bash
# E2E on a real Android device/emulator. Without E2E_EMAIL/E2E_PASSWORD the
# happy-path case is skipped and the remaining sign-in checks still run.
flutter test integration_test -d <device_id> \
  --dart-define-from-file=.env \
  --dart-define=E2E_EMAIL=<email> --dart-define=E2E_PASSWORD=<password>

# Screenshot tooling lives outside test/ so it never runs in CI. It writes
# PNGs into docs/screenshots/ using the Flutter test renderer.
flutter test tool/screenshots/status_chip_screenshots_test.dart
```

There is no separate lint task. CI runs `flutter analyze --no-fatal-infos --no-fatal-warnings` (fails on errors only), `flutter test --coverage`, a Postgres migration/function test, and Android/web builds.

## Architecture

Layered structure under `lib/`. Controllers depend on repositories; repositories depend on Supabase; features consume controllers via `provider`. Dependencies are wired in `main.dart` using `MultiProvider`.

```
lib/
  main.dart                  # Supabase init + Provider tree composition + MaterialApp
  core/
    constrants/              # AppColors, AppGradients, AppSizes (note: typo "constrants")
    cancellation_policy.dart # Free-cancel window / late / no-show fee calculation
  data/
    enum/                    # BookingStatus, PaymentStatus, PayoutStatus, ... (displayName lives here)
    object/                  # Domain models (PT, Booking, Payment, Review, ...)
  model/                     # Result<T>, RepoError, ViewState
  repo/                      # Supabase data access
    auth/                    # Authrepo
    errorHandle/             # AuthException -> RepoError (Vietnamese messages)
  controller/                # ChangeNotifier-based state holders
  feature/
    auth/                    # authGate, signInScreen, signUpScreen
    book/                    # booking, PT CV, filters, sessions, cancellation, review, dispute, notifications
      home/                  # HomePage + HomeTab (booking-backed calendar dashboard)
      sessiondisplay/        # session list / tabs
    PTDisplay/               # PT list, favorites page and PT earnings page
    profile/                 # profile view/edit
    specialties/             # specialty picker
  UI/                        # Shared widgets: HeaderBar, favoriteBtn, statusChip, on_train_calendar
  L10n/                      # English/Vietnamese ARB catalogs and generated localizations
```

There is no router package: screens are opened with `Navigator.push`, and `main.dart` declares one named route, `/earnings`.

### Provider tree (`main.dart`)

Repositories (plain `Provider`):
`Authrepo`, `Ptrepository`, `BookingRepository`, `PaymentRepository`, `EarningsRepository`, `PayoutRepository`, `NotificationRepository`, `ReviewRepository`, `FavoriteRepository`.

Controllers (`ChangeNotifierProvider`), constructed in dependency order:

1. `AuthController(repo)` — `signIn`/`signUp`/`signOut`, fetches `UserData` from `profiles`, exposes `ViewState` (`idle`/`loading`/`success`/`error`)
2. `Calendarcontroller()` — calendar focus + bookings-for-selected-date filter (uses `table_calendar`'s `isSameDay`)
3. `Paymentcontroller(repository, authController)` — payment records for bookings
4. `Bookingcontroller(repository, authController, calendarController, paymentController)` — fetches slots/bookings, creates bookings and held payments, cancels with fee
5. `PTEarningsController(earningsRepository, payoutRepository, authController)` — balances, earnings history, payouts
6. `NotificationController(repository, authController)` — list, unread badge, realtime subscription
7. `ReviewController(repository, authController)` — PT reviews
8. `PTController(repo, favoriteRepository, authController, bookingController)` — paginated list, name search, specialty + advanced filters, favorites (ids + loaded trainer profiles), selected PT; calls `initController()` on creation

## Supabase

- Initialized at app start in `main.dart` from `AppConfig.fromEnvironment` (`lib/core/config/app_config.dart`), which reads `SUPABASE_URL` / `SUPABASE_ANON_KEY` through `--dart-define` or `--dart-define-from-file=.env`. No URL or key is committed; a build without both values shows `ConfigErrorScreen`.
- Tables queried by the app: `profiles`, `pt_profiles`, `bookings`, `service_packages`, `time_slots`, `payments`, `payouts`, `pt_earnings`, `reviews`, `favorites`, `notifications`, `disputes`, `platform_settings`.
- RPCs: `create_booking`, `cancel_booking_with_fee`, `request_payout`.
- Database source of truth: numbered files in `supabase/migrations/`; `0001_initial_schema.sql` and `0002_security_and_booking.sql` replace the former prose DDL in `docs/live-schema.md`. Add a new migration for every schema/security change; do not edit the docs copy as SQL.
- `BookingRepository._bookingWithProfilesSelect` (used by `fetchBookingByPTID`, `fetchBookingsByClientId`, `fetchBookingById`, `createBooking`) joins `pt_profiles!inner` and disambiguates the two `profiles` FKs with `profiles!pt_profiles_id_fkey` and `profiles!bookings_client_id_fkey`; keep those hints when changing the select.
- Booking lifecycle queries live in `BookingRepository`; service package/time slot queries live in `repo/scheduleRepository.dart` and dispute queries in `repo/disputeRepository.dart`. `BookingRepository` forwards the old schedule/dispute methods so existing callers and test fakes keep working.
- `Ptrepository.getPTsWithLimit` filters `pt_profiles.status = 'active'` and joins the owner row through `profiles!pt_profiles_id_fkey`.
- `Authrepo.getCurrentUser` does `.from('profiles').select().eq('id', user.id).single()`; `Authrepo.signUp` inserts `profiles` with `role: role.dbValue` (`"Client"` or `"PT"`).

## Key conventions

- All UI must use `AppColors` / `AppGradients` from `lib/core/constrants/app_colors.dart` and sizes from `app_size.dart`. Primary brand is `aquaTeal` (#50C9C3); see `designPrinciple.md`.
- Repository return type is `Future<Result<T>>` (see `lib/model/result.dart`), with `data`/`error` and `isSuccess`/`isError`. A null payload is a successful `Result` for void writes. Map Supabase errors to `RepoError` (`repo/errorHandle/authErrorHandle.dart` for auth).
- Domain models use `fromMap` / `toMap` for Supabase JSON interop.
- Status labels come from the enum's `displayName` and are rendered through the shared `StatusChip`/`StatusIcon` in `lib/UI/statusChip.dart`; never re-type status strings in widgets.
- Shared widgets live in `lib/UI/`; the calendar shell is `lib/UI/on_train_calendar.dart` and is used by both `HomeTab` and `BookingScreen`.
- Specialty filtering matches `PT.bio` or `PT.headline` (there is no specialty column on `pt_profiles`); name search matches `fullName` or `headline`. `filterBySpecialty(null)` clears the specialty; the PT list shows an active-specialty chip.
- The PT list lives in `feature/PTDisplay/ptlistpage.dart`; its filter page is `feature/book/filterpage.dart` and returns a `PTFilter`.
- Favorites are stored in `favorites` (`client_id`, `pt_id`). `FavoriteRepository.fetchFavoritePTs` joins `pt_profiles!inner` + `profiles!pt_profiles_id_fkey` so the favorites screen can show trainers outside the first PT-list page; `PTController.loadFavoritePTs` owns its list/loading/error state and keeps `favoritePtIds` and the legacy `PT.isFavorite` flags in sync. `feature/PTDisplay/favorites_page.dart` is opened from the Home **Favorite** category and the Profile **Favorite** menu item; removing a favorite reuses `PTController.toggleFavorite` (optimistic with rollback).
- `BookingScreen` renders an hour-slot grid; booking writes go through `Bookingcontroller.createBooking` / `insertBooking` and the `create_booking` RPC. `CancelAppoint` takes a `bookingId` and calls `cancelBookingWithFee`, which delegates fee calculation to the RPC (mirrored by `core/cancellation_policy.dart` for previews/tests).
- Session tabs (`sessionpage.dart`) filter the live `Bookingcontroller` lists (`completed`/`upcoming`/`cancelled`/`disputed`/`noShow`).
- `HomeTab`'s `HomeCalendar` renders the signed-in user's `Bookingcontroller.sessionBookings` (today selected by default; tiles show the counterpart, time range and `StatusChip`, tapping opens `YourSessionPage`). Both it and `SessionPage` call `Bookingcontroller.ensureSessionsLoaded()`, which dedupes the role-scoped query per account/role and retries after a failure.
- Deprecated APIs are off limits: use `color.withValues(alpha:)` (not `withOpacity`) and `WidgetStateProperty` (not `MaterialStateProperty`). No `print()` in shipped code (`avoid_print`). Guard `BuildContext` with `mounted`/`context.mounted` after `await`.

## Testing

- `test/` holds the unit/widget suite; it uses the fakes/mocks in `test/test_utils/` and does not need a live Supabase project.
- `test/hygiene/repo_hygiene_test.dart` covers `tool/hygiene/check_repo_hygiene.dart`, which CI also runs before analyze/test. Local test-account seed SQL lives in the tracked `docs/database/db-test-accounts.local.sql.example` template; developers copy it to the gitignored `*.local.sql` file before filling in a throwaway password.
- `integration_test/sign_in_test.dart` boots the real app and needs a device and, for the happy path, real credentials.
- `tool/screenshots/*_test.dart` are local documentation tools that render widgets and write before/after PNGs to `docs/screenshots/`. Keep new ones outside `test/` so CI does not run them.
- Analyzer state at the time of writing: 0 errors, 0 warnings, 41 `file_names`/deprecation infos. These are pre-existing; CI does not fail on them.

## Known issues / things to know

- `lib/core/constrants/` is a misspelling of "constants" — kept for compatibility; do not create a parallel `constants/` folder.
- `authControlller.dart` has a double-l typo in the filename (matches the import in `main.dart`).
- UI localization is wired through `lib/L10n/` and `l10n.yaml`; English and Vietnamese catalogs are generated into committed `app_localizations*.dart` files. Use `context.l10n` in widgets and keep repository/controller error contracts stable unless a UI translation is explicitly required.
- Release blockers are tracked in issues #7 (generate and back up the Android upload key with `tool/release/create_upload_keystore.dart`, verify release artifacts with `tool/release/verify_release_signature.dart`, and select an iOS development team in Xcode) and #13 (initial schema exists only in `docs/live-schema.md`; committed migrations start at `0013`). Test-account passwords are no longer stored in the repo and `tool/hygiene/check_repo_hygiene.dart` guards against regressions; rotate the old passwords in Supabase if they were ever shared.

## Reading order for new contributors

1. `lib/main.dart` — Supabase init, Provider wiring, named route
2. `lib/model/result.dart` and `lib/model/error.dart` — error envelope
3. `lib/feature/auth/authGate.dart` — auth-driven routing
4. One repository (e.g. `repo/auth/authRepo.dart`) + its controller (`controller/authControlller.dart`)
5. `lib/core/constrants/app_colors.dart` + `designPrinciple.md` — visual language
6. A representative feature screen (e.g. `lib/feature/book/home/homepage.dart`)
