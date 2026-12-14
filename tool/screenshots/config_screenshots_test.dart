// Renders the startup screen shown when a build has no Supabase credentials
// and writes a PNG to docs/screenshots/. Run manually from the repository
// root:
//
//   flutter test tool/screenshots/config_screenshots_test.dart
//
// There is no "before" image: before this screen existed, a build without
// credentials started the app against empty endpoints, so sign-in failed with
// a network error instead of explaining what was missing.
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
import 'package:ontrain/core/config/app_config.dart';
import 'package:ontrain/feature/config/configErrorScreen.dart';

const _screenshotWidth = 430.0;
const _screenshotHeight = 932.0;

final GlobalKey _captureKey = GlobalKey();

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

  // The code blocks ask for the generic "monospace" family, which the test
  // renderer does not ship. Register a system font if one is available so the
  // commands are readable; the screen itself is unaffected.
  const monoCandidates = [
    r'C:\Windows\Fonts\consola.ttf',
    '/System/Library/Fonts/Menlo.ttc',
    '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',
    '/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf',
  ];
  for (final path in monoCandidates) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final loader = FontLoader('monospace')
      ..addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
    await loader.load();
    break;
  }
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

void main() {
  setUpAll(_loadFonts);

  testWidgets('setup screen for a build without credentials', (tester) async {
    await tester.binding.setSurfaceSize(
      const Size(_screenshotWidth, _screenshotHeight),
    );

    await tester.pumpWidget(
      RepaintBoundary(
        key: _captureKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: const ConfigErrorScreen(
            config: AppConfig(supabaseUrl: '', supabaseAnonKey: ''),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Supabase is not configured'), findsOneWidget);
    expect(find.text(AppConfig.supabaseUrlKey), findsOneWidget);
    expect(find.text(AppConfig.supabaseAnonKeyKey), findsOneWidget);

    await _capture(tester, 'config-missing-credentials.png');
  });
}
