import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/feature/profile/updateprofilepage.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';

import '../test_utils/mock_supabase.mocks.dart';

UserData _user({
  String fullName = 'Nguyễn Văn Hưng',
  String? phone = '+84 912 345 678',
  DateTime? dateOfBirth,
  String? gender,
  String? avatarUrl,
}) {
  return UserData(
    id: 'client-1',
    email: 'hung.nguyen@ontrain.vn',
    fullName: fullName,
    phone: phone,
    dateOfBirth: dateOfBirth ?? DateTime(1995, 4, 12),
    gender: gender,
    avatarUrl: avatarUrl,
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  UserData user;
  Result<UserData>? updateResult;
  Future<void>? updateGate;
  int updateCalls = 0;
  String? lastFullName;
  String? lastPhone;
  DateTime? lastDateOfBirth;
  String? lastGender;

  @override
  Future<Result<UserData>> getCurrentUser() async => Result.success(user);

  @override
  Future<Result<UserData>> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    DateTime? dateOfBirth,
    String? gender,
  }) async {
    updateCalls++;
    lastFullName = fullName;
    lastPhone = phone;
    lastDateOfBirth = dateOfBirth;
    lastGender = gender;
    if (updateGate != null) await updateGate;
    if (updateResult != null) return updateResult!;
    user = user.copyWith(
      fullName: fullName,
      phone: phone,
      dateOfBirth: dateOfBirth,
      gender: gender,
    );
    return Result.success(user);
  }
}

Future<AuthController> _pumpProfilePage(
  WidgetTester tester,
  UserData user, {
  _FakeAuthrepo? repo,
  Size surfaceSize = const Size(430, 932),
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final authRepo = repo ?? _FakeAuthrepo(user);
  final auth = AuthController(repo: authRepo);
  await auth.getCurrentUserData();

  await tester.pumpWidget(
    ChangeNotifierProvider<AuthController>.value(
      value: auth,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ProfilePage(isMainScreen: true),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _openEditPage(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  expect(find.byType(ProfileUpdatePage), findsOneWidget);
}

void main() {
  testWidgets('ProfilePage shows the signed-in user instead of placeholders', (
    tester,
  ) async {
    await _pumpProfilePage(tester, _user());

    expect(find.text('Jane Doe'), findsNothing);
    expect(find.text('janedone@gmail.com'), findsNothing);
    expect(find.text('Nguyễn Văn Hưng'), findsOneWidget);
    expect(find.text('+84 912 345 678'), findsOneWidget);
    expect(find.text('hung.nguyen@ontrain.vn'), findsOneWidget);
  });

  testWidgets('ProfilePage falls back when name and phone are missing', (
    tester,
  ) async {
    await _pumpProfilePage(tester, _user(fullName: '  ', phone: null));

    expect(find.text('OnTrain user'), findsOneWidget);
    expect(find.text('Phone not set'), findsOneWidget);
    expect(find.text('hung.nguyen@ontrain.vn'), findsOneWidget);
  });

  testWidgets('glass profile layout fits a narrow phone without overflow', (
    tester,
  ) async {
    await _pumpProfilePage(tester, _user(), surfaceSize: const Size(320, 640));

    expect(find.text('Nguyễn Văn Hưng'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.dragUntilVisible(
      find.text('Log Out'),
      find.byType(SingleChildScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(find.text('Log Out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'saving full name updates only that field and keeps the page open',
    (tester) async {
      final repo = _FakeAuthrepo(_user());
      final auth = await _pumpProfilePage(tester, repo.user, repo: repo);

      await _openEditPage(tester);

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const Key('profile-full-name-field')),
            )
            .controller!
            .text,
        'Nguyễn Văn Hưng',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('profile-phone-field')))
            .controller!
            .text,
        '+84 912 345 678',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('profile-email-field')))
            .controller!
            .text,
        'hung.nguyen@ontrain.vn',
      );
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('profile-email-field')),
                matching: find.byType(EditableText),
              ),
            )
            .readOnly,
        isTrue,
      );

      await tester.enterText(
        find.byKey(const Key('profile-full-name-field')),
        '  Trần Minh  ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile-full-name-save-button')));
      await tester.pumpAndSettle();

      expect(repo.updateCalls, 1);
      expect(repo.lastFullName, 'Trần Minh');
      expect(repo.lastPhone, '+84 912 345 678');
      expect(repo.lastDateOfBirth, DateTime(1995, 4, 12));
      expect(repo.lastGender, isNull);
      expect(auth.user!.fullName, 'Trần Minh');
      expect(auth.user!.phone, '+84 912 345 678');
      expect(find.byType(ProfileUpdatePage), findsOneWidget);
      expect(find.text('Profile updated'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const Key('profile-full-name-field')),
            )
            .controller!
            .text,
        'Trần Minh',
      );

      Navigator.of(tester.element(find.byType(ProfileUpdatePage))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(ProfileUpdatePage), findsNothing);
      expect(find.text('Trần Minh'), findsOneWidget);
      expect(find.text('+84 912 345 678'), findsOneWidget);
    },
  );

  testWidgets('saving a field does not persist unsaved edits in other fields', (
    tester,
  ) async {
    final repo = _FakeAuthrepo(_user());
    final auth = await _pumpProfilePage(tester, repo.user, repo: repo);
    await _openEditPage(tester);

    await tester.enterText(
      find.byKey(const Key('profile-full-name-field')),
      'Trần Minh',
    );
    await tester.enterText(
      find.byKey(const Key('profile-phone-field')),
      '+84 901 234 567',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile-phone-save-button')));
    await tester.pumpAndSettle();

    expect(repo.updateCalls, 1);
    expect(repo.lastPhone, '+84 901 234 567');
    expect(repo.lastFullName, 'Nguyễn Văn Hưng');
    expect(auth.user!.phone, '+84 901 234 567');
    expect(auth.user!.fullName, 'Nguyễn Văn Hưng');
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('profile-full-name-field')),
          )
          .controller!
          .text,
      'Trần Minh',
    );

    await tester.tap(find.byKey(const Key('profile-full-name-save-button')));
    await tester.pumpAndSettle();

    expect(repo.updateCalls, 2);
    expect(repo.lastFullName, 'Trần Minh');
    expect(repo.lastPhone, '+84 901 234 567');
  });

  testWidgets('only one field can be saved at a time', (tester) async {
    final repo = _FakeAuthrepo(_user());
    final gate = Completer<void>();
    repo.updateGate = gate.future;
    final auth = await _pumpProfilePage(tester, repo.user, repo: repo);
    await _openEditPage(tester);

    await tester.enterText(
      find.byKey(const Key('profile-full-name-field')),
      'Trần Minh',
    );
    await tester.enterText(
      find.byKey(const Key('profile-phone-field')),
      '+84 901 234 567',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile-full-name-save-button')));
    await tester.pump();

    expect(repo.updateCalls, 1);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('profile-full-name-field')),
          )
          .enabled,
      isFalse,
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('profile-phone-field')))
          .enabled,
      isFalse,
    );

    await tester.tap(find.byKey(const Key('profile-phone-save-button')));
    await tester.pump();
    expect(repo.updateCalls, 1);

    gate.complete();
    await tester.pumpAndSettle();

    expect(auth.user!.fullName, 'Trần Minh');
    expect(auth.user!.phone, '+84 912 345 678');
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('profile-full-name-field')),
          )
          .enabled,
      isTrue,
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('profile-phone-field')))
          .enabled,
      isTrue,
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('profile-phone-field')))
          .controller!
          .text,
      '+84 901 234 567',
    );
  });

  testWidgets('date of birth picker updates the value that is saved', (
    tester,
  ) async {
    final repo = _FakeAuthrepo(_user());
    await _pumpProfilePage(tester, repo.user, repo: repo);
    await _openEditPage(tester);

    await tester.tap(find.byKey(const Key('profile-dob-field')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('15').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final expected = DateTime(1995, 4, 15);
    final materialL10n = MaterialLocalizations.of(
      tester.element(find.byType(ProfileUpdatePage)),
    );
    expect(find.text(materialL10n.formatMediumDate(expected)), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-dob-save-button')));
    await tester.pumpAndSettle();

    expect(repo.updateCalls, 1);
    expect(repo.lastDateOfBirth, expected);
    expect(repo.lastFullName, 'Nguyễn Văn Hưng');
    expect(find.byType(ProfileUpdatePage), findsOneWidget);
  });

  testWidgets('gender picker updates the default avatar and is saved', (
    tester,
  ) async {
    final repo = _FakeAuthrepo(_user());
    await _pumpProfilePage(tester, repo.user, repo: repo);
    expect(find.byIcon(Icons.person_rounded), findsOneWidget);

    await _openEditPage(tester);
    await tester.tap(find.byKey(const Key('profile-gender-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Female').last);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.woman_rounded), findsOneWidget);

    await tester.tap(find.byKey(const Key('profile-gender-save-button')));
    await tester.pumpAndSettle();

    expect(repo.updateCalls, 1);
    expect(repo.lastGender, 'female');
    expect(repo.lastFullName, 'Nguyễn Văn Hưng');
    expect(find.byType(ProfileUpdatePage), findsOneWidget);

    Navigator.of(tester.element(find.byType(ProfileUpdatePage))).pop();
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.woman_rounded), findsOneWidget);
  });

  testWidgets('glass edit profile layout fits a narrow phone', (tester) async {
    await _pumpProfilePage(
      tester,
      _user(),
      repo: _FakeAuthrepo(_user()),
      surfaceSize: const Size(320, 640),
    );
    await _openEditPage(tester);

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.byKey(const Key('profile-full-name-field')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.dragUntilVisible(
      find.byKey(const Key('profile-gender-field')),
      find.byType(SingleChildScrollView),
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('profile-gender-field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile avatar prefers the saved picture URL', (tester) async {
    await _pumpProfilePage(
      tester,
      _user(gender: 'male', avatarUrl: 'https://example.com/avatar.jpg'),
    );

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets(
    'saving without a full name shows an error and does not persist',
    (tester) async {
      final repo = _FakeAuthrepo(_user());
      await _pumpProfilePage(tester, repo.user, repo: repo);
      await _openEditPage(tester);

      await tester.enterText(
        find.byKey(const Key('profile-full-name-field')),
        '   ',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile-full-name-save-button')));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your full name'), findsOneWidget);
      expect(repo.updateCalls, 0);
      expect(find.byType(ProfileUpdatePage), findsOneWidget);
    },
  );

  testWidgets('a failed save keeps the form open and reports the error', (
    tester,
  ) async {
    final repo = _FakeAuthrepo(_user());
    repo.updateResult = Result.failure(
      RepoError(message: 'Failed to update profile', code: 500),
    );
    final auth = await _pumpProfilePage(tester, repo.user, repo: repo);
    await _openEditPage(tester);

    await tester.enterText(
      find.byKey(const Key('profile-full-name-field')),
      'Trần Minh',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('profile-full-name-save-button')));
    await tester.pumpAndSettle();

    expect(repo.updateCalls, 1);
    expect(find.byType(ProfileUpdatePage), findsOneWidget);
    expect(find.text('Failed to update profile'), findsOneWidget);
    expect(auth.user!.fullName, 'Nguyễn Văn Hưng');
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('profile-full-name-field')),
          )
          .enabled,
      isTrue,
    );
  });
}
