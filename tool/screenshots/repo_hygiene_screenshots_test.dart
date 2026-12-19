// Renders the real output of tool/hygiene/check_repo_hygiene.dart and writes
// the proof image to docs/screenshots/repo-hygiene-check.png. Run manually
// from the repository root:
//
//   flutter test tool/screenshots/repo_hygiene_screenshots_test.dart
//
// This file lives outside test/ on purpose: it loads local fonts and renders a
// marketing-style proof card, so CI should not run it.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../hygiene/repo_hygiene.dart';

const _screenshotWidth = 920.0;
const _screenshotHeight = 560.0;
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
  if (line == 'Repository hygiene check') return const Color(0xFFF8FAFC);
  if (line.endsWith(').')) return const Color(0xFF4ADE80);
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
                    'OnTrain · repository hygiene proof',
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
                        text: 'dart run tool/hygiene/check_repo_hygiene.dart',
                        style: TextStyle(color: Color(0xFFF8FAFC)),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 16,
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
                        fontSize: 16,
                        height: 1.35,
                        fontWeight: line == 'Repository hygiene check'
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

  testWidgets('repository hygiene check proof', (tester) async {
    final report = await tester.runAsync(
      () => checkRepository(root: Directory.current),
    );
    expect(report, isNotNull);
    expect(report!.passed, isTrue, reason: report.formatLines().join('\n'));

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
                  _ReportCard(lines: report.formatLines()),
                  const SizedBox(height: 22),
                  const Text(
                    'Generated from the live checker output · issue #9 repo hygiene follow-up',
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

    expect(find.text('Repository hygiene check'), findsOneWidget);
    expect(
      find.textContaining('PASS  no committed credentials'),
      findsOneWidget,
    );
    expect(find.textContaining('passed (5 checks)'), findsOneWidget);

    await _capture(tester, 'repo-hygiene-check.png');
  });
}
