// End-to-end sign-in tests.
//
// Run on a connected device or emulator:
//   flutter test integration_test -d <device_id>
//
// Note: the web target is not an option here — Flutter does not support
// integration tests on web devices ("Web devices are not supported for
// integration tests yet"), which is why this suite targets Android.
//
// The happy-path test needs real credentials. Pass them at build time:
//   flutter test integration_test -d emulator-5554 \
//     --dart-define=E2E_EMAIL=client1@test.com \
//     --dart-define=E2E_PASSWORD=Test123456
//
// When E2E_EMAIL / E2E_PASSWORD are not supplied the happy-path test is
// skipped and the rest of the suite still runs.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ontrain/feature/auth/signInScreen.dart';
import 'package:ontrain/feature/book/home/homepage.dart';
import 'package:ontrain/main.dart' as app;
import 'package:supabase_flutter/supabase_flutter.dart';

const String _e2eEmail = String.fromEnvironment('E2E_EMAIL');
const String _e2ePassword = String.fromEnvironment('E2E_PASSWORD');

// Not `const`: String.isNotEmpty can't be evaluated in a constant expression.
final bool _hasCredentials = _e2eEmail.isNotEmpty && _e2ePassword.isNotEmpty;

Finder get _emailField => find.byType(TextField).at(0);
Finder get _passwordField => find.byType(TextField).at(1);
Finder get _submitButton => find.widgetWithText(ElevatedButton, 'Sign In');

Future<void> waitFor(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 30),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump();
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
  fail('Timed out after ${timeout.inSeconds}s waiting for: $finder');
}

/// Boots the real app and guarantees it lands on [SignInScreen].
Future<void> bootSignedOut(WidgetTester tester) async {
  await app.main();

  // Supabase persists a session between test cases; drop it so the auth gate
  // shows the sign-in screen instead of the home page.
  if (Supabase.instance.client.auth.currentSession != null) {
    await Supabase.instance.client.auth.signOut();
  }

  await waitFor(tester, find.byType(SignInScreen));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sign-in screen renders its form', (tester) async {
    await bootSignedOut(tester);

    expect(find.byType(SignInScreen), findsOneWidget);
    expect(_emailField, findsOneWidget);
    expect(_passwordField, findsOneWidget);
    expect(_submitButton, findsOneWidget);

    // "Sign In" appears twice on purpose: header title + button label.
    expect(find.text('Sign In'), findsNWidgets(2));
  });

  testWidgets('holding the eye icon reveals the password', (tester) async {
    await bootSignedOut(tester);

    final password = tester.widget<TextField>(_passwordField);
    expect(password.obscureText, isTrue);

    await tester.enterText(_passwordField, 'super-secret');
    await tester.pump();

    final eyeIcon = find.byIcon(Icons.visibility);
    await tester.ensureVisible(eyeIcon);
    final gesture = await tester.startGesture(tester.getCenter(eyeIcon));
    // onTapDown only fires after kPressTimeout (100 ms) once the tap has won
    // the gesture arena, so a zero-duration pump is not enough.
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<TextField>(_passwordField).obscureText,
      isFalse,
      reason: 'holding the eye icon should reveal the password',
    );

    await gesture.up();
    await tester.pump();
    expect(
      tester.widget<TextField>(_passwordField).obscureText,
      isTrue,
      reason: 'releasing the eye icon should hide the password again',
    );
  });

  testWidgets('submitting an empty form shows a validation error', (
    tester,
  ) async {
    await bootSignedOut(tester);

    await tester.ensureVisible(_submitButton);
    await tester.tap(_submitButton);
    await tester.pump();

    await waitFor(tester, find.text('Please enter both email and password'));

    // Validation runs before any network call, so we must stay on the screen.
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('submitting wrong credentials keeps the user signed out', (
    tester,
  ) async {
    await bootSignedOut(tester);

    await tester.enterText(_emailField, 'nobody-at-all@ontrain.test');
    await tester.enterText(_passwordField, 'definitely-not-the-password');
    await tester.pump();

    await tester.ensureVisible(_submitButton);
    await tester.tap(_submitButton);

    // Loading state replaces the button label with a spinner.
    await waitFor(tester, find.byKey(const ValueKey('loading')));

    // Wait for the backend to reject the credentials.
    await waitFor(tester, find.byType(SnackBar));

    expect(
      find.byType(SignInScreen),
      findsOneWidget,
      reason: 'a failed sign-in must never navigate away',
    );
    expect(Supabase.instance.client.auth.currentSession, isNull);
  });

  testWidgets(
    'signing in with valid credentials lands on the home page',
    (tester) async {
      await bootSignedOut(tester);

      await tester.enterText(_emailField, _e2eEmail);
      await tester.enterText(_passwordField, _e2ePassword);
      await tester.pump();

      await tester.ensureVisible(_submitButton);
      await tester.tap(_submitButton);

      await waitFor(tester, find.byType(HomePage));

      expect(find.byType(SignInScreen), findsNothing);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(
        Supabase.instance.client.auth.currentSession,
        isNotNull,
        reason: 'a session must be established after a successful sign-in',
      );
    },
    // Skipped unless credentials are passed with --dart-define, so the rest
    // of the suite still runs without a seeded test account.
    skip: !_hasCredentials,
  );
}
