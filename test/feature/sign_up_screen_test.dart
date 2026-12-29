import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/auth/signUpScreen.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test_utils/mock_supabase.mocks.dart';

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo({this.userData}) : super(supabaseClient: MockSupabaseClient());

  final UserData? userData;
  Result<void>? googleResult;
  Completer<Result<void>>? googlePending;
  Result<User>? signUpResult;
  int googleCalls = 0;
  int signUpCalls = 0;
  UserRole? lastRole;

  @override
  Future<Result<void>> signInWithGoogle() async {
    googleCalls++;
    final pending = googlePending;
    if (pending != null) return pending.future;
    return googleResult ?? Result<void>.success(null);
  }

  @override
  Future<Result<UserData>> getCurrentUser() async {
    return Result.success(userData!);
  }

  @override
  Future<Result<User>> signUp(
    String email,
    String password,
    UserRole role,
    String fullName,
    DateTime dateOfBirth,
  ) async {
    signUpCalls++;
    lastRole = role;
    return signUpResult ??
        Result<User>.failure(RepoError(message: 'unused', code: 500));
  }
}

final _authUser = User(
  id: 'user-1',
  appMetadata: const {},
  userMetadata: const {},
  aud: 'authenticated',
  createdAt: '2026-01-01T00:00:00Z',
  email: 'new@ontrain.test',
);

UserData _userData() => UserData(
  id: 'user-1',
  email: 'new@ontrain.test',
  fullName: 'New User',
  role: UserRole.client,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

Widget _app(AuthController controller) {
  return ChangeNotifierProvider<AuthController>.value(
    value: controller,
    child: const MaterialApp(home: SignupScreen()),
  );
}

Widget _rootWithPush(AuthController controller) {
  return ChangeNotifierProvider<AuthController>.value(
    value: controller,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SignupScreen())),
              child: const Text('open sign up'),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder get _googleButton => find.byKey(const ValueKey('google-sign-up'));
Finder get _submitButton => find.widgetWithText(ElevatedButton, 'Sign Up');

Future<void> _openSignup(WidgetTester tester, AuthController controller) async {
  await tester.pumpWidget(_rootWithPush(controller));
  await tester.tap(find.text('open sign up'));
  await tester.pumpAndSettle();
  expect(find.byType(SignupScreen), findsOneWidget);
}

void main() {
  testWidgets('renders the glass form and Google sign-up button', (
    tester,
  ) async {
    await tester.pumpWidget(_app(AuthController(repo: _FakeAuthrepo())));
    await tester.pumpAndSettle();

    expect(find.byType(SignupScreen), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Sign up'), findsOneWidget);
    expect(_submitButton, findsOneWidget);
    expect(find.text('or sign up with'), findsOneWidget);
    expect(_googleButton, findsOneWidget);
    expect(find.text('Sign up with Google'), findsOneWidget);
    expect(find.text('Select role'), findsOneWidget);
    expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);
  });

  testWidgets('email sign-up requires an account type', (tester) async {
    final repo = _FakeAuthrepo();
    await tester.pumpWidget(_app(AuthController(repo: repo)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(_submitButton);
    await tester.tap(_submitButton);
    await tester.pumpAndSettle();

    expect(
      find.text('Please fill in all fields and choose an account type'),
      findsOneWidget,
    );
    expect(repo.signUpCalls, 0);
  });

  testWidgets('the Google sign-up button reports a failed launch', (
    tester,
  ) async {
    final repo = _FakeAuthrepo()
      ..googleResult = Result<void>.failure(
        RepoError(message: 'Không thể mở trang đăng nhập Google', code: 500),
      );
    final controller = AuthController(repo: repo);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(_googleButton);
    await tester.tap(_googleButton);
    await tester.pumpAndSettle();

    expect(repo.googleCalls, 1);
    expect(controller.state, ViewState.error);
    expect(controller.googleSignInLoading, isFalse);
    expect(find.text('Không thể mở trang đăng nhập Google'), findsOneWidget);
    expect(find.byType(SignupScreen), findsOneWidget);
  });

  testWidgets('the Google sign-up button shows progress and ignores taps', (
    tester,
  ) async {
    final pending = Completer<Result<void>>();
    final repo = _FakeAuthrepo()..googlePending = pending;
    final controller = AuthController(repo: repo);
    await tester.pumpWidget(_app(controller));
    await tester.pumpAndSettle();

    await tester.ensureVisible(_googleButton);
    await tester.tap(_googleButton);
    await tester.pump();

    expect(repo.googleCalls, 1);
    expect(controller.googleSignInLoading, isTrue);
    expect(
      find.descendant(
        of: _googleButton,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );

    await tester.tap(_googleButton, warnIfMissed: false);
    await tester.pump();
    expect(repo.googleCalls, 1, reason: 'a second tap must not relaunch OAuth');

    pending.complete(Result<void>.success(null));
    await tester.pumpAndSettle();
    expect(controller.googleSignInLoading, isFalse);
  });

  testWidgets(
    'a Google sign-up closes the screen once the session profile loads',
    (tester) async {
      final repo = _FakeAuthrepo(userData: _userData());
      final controller = AuthController(repo: repo);
      await _openSignup(tester, controller);

      await tester.ensureVisible(_googleButton);
      await tester.tap(_googleButton);
      await tester.pumpAndSettle();

      expect(repo.googleCalls, 1);
      expect(
        find.byType(SignupScreen),
        findsOneWidget,
        reason: 'the session arrives later through the auth deep link',
      );

      await controller.getCurrentUserData();
      await tester.pumpAndSettle();

      expect(find.byType(SignupScreen), findsNothing);
      expect(find.text('open sign up'), findsOneWidget);
    },
  );

  testWidgets('email sign-up closes the screen after creating the account', (
    tester,
  ) async {
    final repo = _FakeAuthrepo()
      ..signUpResult = Result<User>.success(_authUser);
    final controller = AuthController(repo: repo);
    await _openSignup(tester, controller);

    await tester.enterText(find.byType(TextField).at(0), 'New User');
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    await tester.enterText(find.byType(TextField).at(2), 'new@ontrain.test');

    await tester.ensureVisible(find.byType(DropdownButton<UserRole>));
    await tester.tap(find.byType(DropdownButton<UserRole>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Client').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(_submitButton);
    await tester.tap(_submitButton);
    await tester.pumpAndSettle();

    expect(repo.signUpCalls, 1);
    expect(repo.lastRole, UserRole.client);
    expect(find.byType(SignupScreen), findsNothing);
    expect(find.text('open sign up'), findsOneWidget);
  });
}
