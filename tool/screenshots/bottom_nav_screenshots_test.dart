// Renders the glassmorphism bottom navigation dock over the home backdrop.
// Run manually from the repository root:
//
//   flutter test tool/screenshots/bottom_nav_screenshots_test.dart
//
// This file lives outside test/ on purpose: it needs the Flutter SDK's Roboto
// and MaterialIcons fonts to produce readable screenshots, so it is a local
// documentation tool rather than part of the CI test suite.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/UI/glass_bottom_nav.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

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
}

Widget _destination({
  required IconData icon,
  required IconData selectedIcon,
  required String label,
  Widget? unselectedIconWidget,
}) {
  return NavigationDestination(
    selectedIcon: Icon(selectedIcon, color: AppColors.tealDeep),
    icon: unselectedIconWidget ?? Icon(icon, color: AppColors.gray600),
    label: label,
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('renders the glass bottom navigation dock', (tester) async {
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
            backgroundColor: AppColors.greyAqua,
            extendBody: true,
            body: Stack(
              fit: StackFit.expand,
              children: [
                const GlassBackdrop(),
                ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                  itemCount: 11,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return GlassSurface(
                      borderRadius: 22,
                      padding: EdgeInsets.zero,
                      child: Container(
                        height: 84,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              AppColors.aquaTeal.withValues(
                                alpha: 0.22 + (index % 3) * 0.08,
                              ),
                              AppColors.mintLight.withValues(alpha: 0.14),
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppGradients.brand,
                              ),
                              child: const Icon(
                                Icons.fitness_center_rounded,
                                color: AppColors.light,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Training session ${index + 1}',
                                    style: const TextStyle(
                                      color: AppColors.gray900,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Strength & mobility · 60 min',
                                    style: TextStyle(
                                      color: AppColors.gray700.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
            bottomNavigationBar: GlassBottomNav(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
              destinations: [
                _destination(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: 'Home',
                ),
                _destination(
                  icon: Icons.person_search_outlined,
                  selectedIcon: Icons.person_search,
                  label: 'Find PT',
                ),
                _destination(
                  icon: Icons.calendar_month_outlined,
                  selectedIcon: Icons.calendar_month,
                  label: 'Sessions',
                  unselectedIconWidget: Badge(
                    label: const Text('3'),
                    child: const Icon(
                      Icons.calendar_month_outlined,
                      color: AppColors.gray600,
                    ),
                  ),
                ),
                _destination(
                  icon: Icons.person_outline,
                  selectedIcon: Icons.person,
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(_captureKey),
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('docs/screenshots/bottom-nav-after.png')
        ..createSync(recursive: true);
      file.writeAsBytesSync(data!.buffer.asUint8List());
      image.dispose();
    });
  });
}
