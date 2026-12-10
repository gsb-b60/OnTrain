// Renders the real sign-in screen with a fake auth repository and writes PNGs
// to docs/screenshots/. Run manually from the repository root:
//
//   flutter test tool/screenshots/sign_in_screenshots_test.dart
//
// This file lives outside test/ on purpose: it loads the Flutter SDK's Roboto
// and MaterialIcons fonts, so it is a local documentation tool rather than
// part of the CI test suite.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/feature/auth/signInScreen.dart';
import 'package:ontrain/model/error.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo(this.result) : super(supabaseClient: MockSupabaseClient());

  final Result<User> result;

  @override
  Future<Result<User>> signIn(String email, String password) async => result;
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

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null) {
    throw StateError('FLUTTER_ROOT is not set; run with `flutter test`.');
  }
  final fontsDir = Directory('$flutterRoot/bin/cache/artifacts/material_fonts');
  if (!fontsDir.existsSync()) {
    throw StateError('Flutter fonts not found at ${fontsDir.path}');
  }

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

Future<void> _pumpApp(WidgetTester tester, AuthController controller) async {
  await tester.binding.setSurfaceSize(
    const Size(_screenshotWidth, _screenshotHeight),
  );

  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<AuthController>.value(
        value: controller,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const SignInScreen(),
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
  // toImage() must run in the real async zone: outside it the raster thread
  // leaves a task pending and the test binding hangs while tearing down.
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$fileName')
      ..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> _submit(WidgetTester tester) async {
  final submit = find.widgetWithText(ElevatedButton, 'Sign In');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('sign-in form', (tester) async {
    await _pumpApp(tester, AuthController(repo: _FakeAuthrepo(_success)));

    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    await _capture(tester, 'ci-sign-in-screen.png');
  });

  testWidgets('empty submit shows the validation message', (tester) async {
    await _pumpApp(tester, AuthController(repo: _FakeAuthrepo(_success)));

    await _submit(tester);

    expect(find.text('Please enter both email and password'), findsOneWidget);
    await _capture(tester, 'ci-sign-in-validation.png');
  });

  testWidgets('wrong credentials stay on the sign-in screen', (tester) async {
    final controller = AuthController(repo: _FakeAuthrepo(_wrongCredentials));
    await _pumpApp(tester, controller);

    await tester.enterText(find.byType(TextField).at(0), 'client@ontrain.test');
    await tester.enterText(find.byType(TextField).at(1), 'wrong-password');
    await _submit(tester);

    expect(controller.state, ViewState.error);
    expect(find.text('Sai email hoặc mật khẩu'), findsOneWidget);
    await _capture(tester, 'ci-sign-in-error.png');
  });
}
