// Captures the profile screen and edit form for documentation.
// Run manually from the repository root:
//
//   flutter test tool/screenshots/profile_screenshots_test.dart
//
// The "before" images are recorded against the parent commit with:
//
//   flutter test tool/screenshots/profile_screenshots_test.dart \
//     --dart-define=CAPTURE_PHASE=before
//
// This file lives outside test/ on purpose: it needs the Flutter SDK's Roboto
// and MaterialIcons fonts to produce readable screenshots.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/user.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/feature/profile/updateprofilepage.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;
const _capturePhase = String.fromEnvironment(
  'CAPTURE_PHASE',
  defaultValue: 'after',
);

final GlobalKey _captureKey = GlobalKey();

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.user) : super(supabaseClient: MockSupabaseClient());

  UserData user;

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
    user = user.copyWith(
      fullName: fullName,
      phone: phone,
      dateOfBirth: dateOfBirth,
      gender: gender,
    );
    return Result.success(user);
  }
}

UserData _user() {
  return UserData(
    id: 'client-1',
    email: 'hung.nguyen@ontrain.vn',
    fullName: 'Nguyễn Văn Hưng',
    phone: '+84 912 345 678',
    dateOfBirth: DateTime(1995, 4, 12),
    gender: 'male',
    role: UserRole.client,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
  );
}

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    throw StateError('FLUTTER_ROOT is not set; run with `flutter test`.');
  }
  final fontsDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');

  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(
          File('${fontsDir.path}/$file').readAsBytesSync().buffer.asByteData(),
        ),
      );
    }
    await loader.load();
  }

  await load('Roboto', [
    'roboto-regular.ttf',
    'roboto-medium.ttf',
    'roboto-bold.ttf',
  ]);
  await load('MaterialIcons', ['materialicons-regular.otf']);
}

Future<void> _pump(WidgetTester tester, AuthController auth) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );
  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<AuthController>.value(
        value: auth,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const ProfilePage(isMainScreen: true),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, String fileName) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_captureKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$fileName')
      ..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('captures profile and edit screens', (tester) async {
    final auth = AuthController(repo: _FakeAuthrepo(_user()));
    await auth.getCurrentUserData();
    await _pump(tester, auth);

    await _capture(tester, 'profile-page-$_capturePhase.png');

    if (_capturePhase == 'before') {
      expect(find.text('Jane Doe'), findsOneWidget);
    } else {
      expect(find.text('Nguyễn Văn Hưng'), findsOneWidget);
    }

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    await _capture(tester, 'profile-edit-$_capturePhase.png');

    if (_capturePhase != 'before') {
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-full-name-field')),
          matching: find.text('Nguyễn Văn Hưng'),
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('profile-full-name-field')),
        'Trần Minh',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile-full-name-save-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('profile-phone-field')),
        '+84 901 234 567',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile-phone-save-button')));
      await tester.pumpAndSettle();

      Navigator.of(tester.element(find.byType(ProfileUpdatePage))).pop();
      await tester.pumpAndSettle();

      expect(find.byType(ProfileUpdatePage), findsNothing);
      expect(find.text('Trần Minh'), findsOneWidget);
      expect(find.text('+84 901 234 567'), findsOneWidget);
      expect(find.text('Profile updated'), findsOneWidget);

      await _capture(tester, 'profile-saved-after.png');
    }
  });
}
