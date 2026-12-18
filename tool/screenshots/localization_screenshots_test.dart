// Captures the sign-in screen in both supported locales for documentation.
// Run manually from the repository root:
//
//   flutter test tool/screenshots/localization_screenshots_test.dart
//
// This local tool is outside test/ so screenshot rendering is not part of CI.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/feature/auth/signInScreen.dart';
import 'package:ontrain/model/result.dart';
import 'package:ontrain/repo/auth/authRepo.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../test/test_utils/mock_supabase.mocks.dart';

const _size = Size(430, 932);
final _captureKey = GlobalKey();

class _FakeAuthrepo extends Authrepo {
  _FakeAuthrepo() : super(supabaseClient: MockSupabaseClient());

  @override
  Future<Result<User>> signIn(String email, String password) async {
    throw StateError('Screenshot does not submit the form');
  }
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

Future<void> _pumpLocale(WidgetTester tester, Locale locale) async {
  await tester.binding.setSurfaceSize(_size);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _captureKey,
      child: ChangeNotifierProvider<AuthController>(
        create: (_) => AuthController(repo: _FakeAuthrepo()),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const SignInScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('captures English and Vietnamese sign-in screens', (
    tester,
  ) async {
    await _pumpLocale(tester, const Locale('en'));
    expect(find.text('Sign In'), findsNWidgets(2));
    await _capture(tester, 'localization-sign-in-en.png');

    await _pumpLocale(tester, const Locale('vi'));
    expect(find.text('Đăng nhập'), findsNWidgets(2));
    await _capture(tester, 'localization-sign-in-vi.png');
  });
}
