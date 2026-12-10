import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/feature/auth/signInScreen.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo({this.result, this.pending})
    : super(supabaseClient: MockSupabaseClient());

  final Result<User>? result;
  final Completer<Result<User>>? pending;
  int signInCalls = 0;
  String? lastEmail;
  String? lastPassword;

  @override
  Future<Result<User>> signIn(String email, String password) async {
    signInCalls++;
    lastEmail = email;
    lastPassword = password;
    final pending = this.pending;
    if (pending != null) return pending.future;
    return result!;
  }
}

final _user = User(
  id: 'user-1',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-01-01T00:00:00Z',
  email: 'client@ontrain.test',
);

final _success = Result<User>.success(_user);

final _wrongCredentials = Result<User>.failure(
  RepoError(message: 'Sai email hoặc mật khẩu', code: 400),
);

Widget _app(AuthController controller) {
  return ChangeNotifierProvider<AuthController>.value(
    value: controller,
    child: const MaterialApp(home: SignInScreen()),
  );
}

Finder get _emailField => find.byType(TextField).at(0);
Finder get _passwordField => find.byType(TextField).at(1);
Finder get _submitButton => find.widgetWithText(ElevatedButton, 'Sign In');

Future<void> _submit(WidgetTester tester) async {
  await tester.ensureVisible(_submitButton);
  await tester.tap(_submitButton);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('renders the email, password and submit controls', (
    tester,
  ) async {
    await tester.pumpWidget(_app(AuthController(repo: _FakeAuthrepo())));

    expect(find.byType(SignInScreen), findsOneWidget);
    expect(_emailField, findsOneWidget);
    expect(_passwordField, findsOneWidget);
    expect(_submitButton, findsOneWidget);
    expect(find.text('Enter your email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    // "Sign In" appears twice: header title + button label.
    expect(find.text('Sign In'), findsNWidgets(2));
  });

  testWidgets(
    'an empty submit reports validation without calling the backend',
    (tester) async {
      final repo = _FakeAuthrepo(result: _success);
      final controller = AuthController(repo: repo);
      await tester.pumpWidget(_app(controller));

      await _submit(tester);

      expect(find.text('Please enter both email and password'), findsOneWidget);
      expect(controller.state, ViewState.error);
      expect(repo.signInCalls, 0);
      expect(find.byType(SignInScreen), findsOneWidget);
    },
  );

  testWidgets('holding the eye icon reveals the password', (tester) async {
    await tester.pumpWidget(_app(AuthController(repo: _FakeAuthrepo())));
    expect(tester.widget<TextField>(_passwordField).obscureText, isTrue);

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

  testWidgets('submits trimmed credentials and confirms a successful sign-in', (
    tester,
  ) async {
    final repo = _FakeAuthrepo(result: _success);
    final controller = AuthController(repo: repo);
    await tester.pumpWidget(_app(controller));

    await tester.enterText(_emailField, '  client@ontrain.test  ');
    await tester.enterText(_passwordField, '  secret123  ');
    await _submit(tester);

    expect(repo.signInCalls, 1);
    expect(repo.lastEmail, 'client@ontrain.test');
    expect(repo.lastPassword, 'secret123');
    expect(controller.state, ViewState.success);
    expect(find.text('Đăng nhập thành công!'), findsOneWidget);
  });

  testWidgets('shows the repository error and stays signed out on failure', (
    tester,
  ) async {
    final controller = AuthController(
      repo: _FakeAuthrepo(result: _wrongCredentials),
    );
    await tester.pumpWidget(_app(controller));

    await tester.enterText(_emailField, 'client@ontrain.test');
    await tester.enterText(_passwordField, 'wrong-password');
    await _submit(tester);

    expect(controller.state, ViewState.error);
    expect(find.text('Sai email hoặc mật khẩu'), findsOneWidget);
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  testWidgets('shows a spinner and ignores a second tap while loading', (
    tester,
  ) async {
    final pending = Completer<Result<User>>();
    final repo = _FakeAuthrepo(pending: pending);
    await tester.pumpWidget(_app(AuthController(repo: repo)));

    await tester.enterText(_emailField, 'client@ontrain.test');
    await tester.enterText(_passwordField, 'secret123');
    await tester.ensureVisible(_submitButton);
    await tester.tap(_submitButton);
    await tester.pump();

    expect(find.byKey(const ValueKey('loading')), findsOneWidget);

    await tester.tap(_submitButton);
    await tester.pump();
    expect(repo.signInCalls, 1, reason: 'a double tap must not sign in twice');

    pending.complete(_success);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('loading')), findsNothing);
  });
}
