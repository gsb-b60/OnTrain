// Renders the real output of tool/release/check_release_readiness.dart and
// writes the proof image to docs/screenshots/release-readiness-check.png. Run
// manually from the repository root:
//
//   flutter test tool/screenshots/release_readiness_screenshots_test.dart
//
// This file lives outside test/ on purpose: it loads local fonts and renders a
// proof card, so CI should not run it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../release/release_readiness.dart';

const _screenshotWidth = 940.0;
const _screenshotHeight = 580.0;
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

  const monoCandidates = [
    r'C:\Windows\Fonts\consola.ttf',
    r'C:\Windows\Fonts\consolab.ttf',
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
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('docs/screenshots/$fileName')
      ..createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

Color _lineColor(String line) {
  if (line.contains('FAIL')) return const Color(0xFFF87171);
  if (line.contains('PASS')) return const Color(0xFF4ADE80);
  if (line.contains('ACTION')) return const Color(0xFFFBBF24);
  if (line.startsWith('Release configuration passed')) {
    return const Color(0xFF4ADE80);
  }
  if (line.startsWith('Release configuration failed')) {
    return const Color(0xFFF87171);
  }
  if (line == 'OnTrain release configuration') {
    return const Color(0xFFF8FAFC);
  }
  if (line.startsWith('        - ')) return const Color(0xFF94A3B8);
  return const Color(0xFFCBD5E1);
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _screenshotWidth - 64,
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1F2937)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFF1F2937))),
            ),
            child: Row(
              children: [
                for (final color in const [
                  Color(0xFFFF5F56),
                  Color(0xFFFFBD2E),
                  Color(0xFF27C93F),
                ]) ...[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                const Expanded(
                  child: Text(
                    'OnTrain · release configuration proof',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 13,
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 44),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: r'$ ',
                        style: TextStyle(
                          color: Color(0xFF4ADE80),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text:
                            'dart run tool/release/check_release_readiness.dart',
                        style: TextStyle(color: Color(0xFFF8FAFC)),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                for (final line in lines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      line,
                      style: TextStyle(
                        color: _lineColor(line),
                        fontFamily: 'monospace',
                        fontSize: 15,
                        height: 1.35,
                        fontWeight: line == 'OnTrain release configuration'
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('release configuration audit proof', (tester) async {
    final report = checkReleaseReadiness(root: Directory.current);
    expect(report.passed, isTrue, reason: report.formatLines().join('\n'));

    final lines = report.formatLines();
    await tester.binding.setSurfaceSize(
      const Size(_screenshotWidth, _screenshotHeight),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: _captureKey,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(fontFamily: 'Roboto'),
          home: Scaffold(
            backgroundColor: const Color(0xFF0B1220),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ReportCard(lines: lines),
                  const SizedBox(height: 22),
                  const Text(
                    'Generated from the live audit · issue #7 release blockers',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('OnTrain release configuration'), findsOneWidget);
    expect(
      find.textContaining('PASS  Android application id is com.gsb.ontrain'),
      findsOneWidget,
    );
    expect(
      find.textContaining('PASS  iOS Info.plist declares camera and photo'),
      findsOneWidget,
    );
    expect(find.textContaining('Release configuration passed'), findsOneWidget);

    await _capture(tester, 'release-readiness-check.png');
  });
}
