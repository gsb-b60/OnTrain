import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/UI/glass_bottom_nav.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

Widget _buildNavHarness({
  required int selectedIndex,
  required ValueChanged<int> onSelected,
  required List<String> labels,
}) {
  return MaterialApp(
    home: Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdrop(),
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 120),
            itemCount: 12,
            itemBuilder: (context, index) => Container(
              height: 72,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [
                    AppColors.aquaTeal.withValues(alpha: 0.35),
                    AppColors.mintLight.withValues(alpha: 0.25),
                  ],
                ),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Content card $index'),
            ),
          ),
        ],
      ),
      bottomNavigationBar: GlassBottomNav(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        destinations: [
          NavigationDestination(
            selectedIcon: const Icon(Icons.home_rounded),
            icon: const Icon(Icons.home_outlined),
            label: labels[0],
          ),
          NavigationDestination(
            selectedIcon: const Icon(Icons.person_search),
            icon: const Icon(Icons.person_search_outlined),
            label: labels[1],
          ),
          NavigationDestination(
            selectedIcon: const Icon(Icons.calendar_month),
            icon: const Icon(Icons.calendar_month_outlined),
            label: labels[2],
          ),
          NavigationDestination(
            selectedIcon: const Icon(Icons.person),
            icon: const Icon(Icons.person_outline),
            label: labels[3],
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('glass bottom nav renders a blurred floating pill', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _buildNavHarness(
        selectedIndex: 0,
        onSelected: (_) {},
        labels: const ['Home', 'Find PT', 'Sessions', 'Profile'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(GlassBottomNav), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Find PT'), findsOneWidget);
    expect(find.text('Sessions'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom nav selections update and fit on a narrow phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var selectedIndex = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _buildNavHarness(
          selectedIndex: selectedIndex,
          onSelected: (index) => setState(() => selectedIndex = index),
          labels: const ['Trang chủ', 'Tìm PT', 'Buổi tập', 'Hồ sơ'],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Tìm PT'));
    await tester.pumpAndSettle();

    expect(selectedIndex, 1);
    expect(find.byIcon(Icons.person_search), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
