import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/data/object/pt_filter.dart';
import 'package:ontrain/feature/book/filterpage.dart';

Future<void> _openFilterPage(
  WidgetTester tester,
  List<PTFilter> captured, {
  PTFilter initialFilter = const PTFilter(),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<PTFilter>(
                  MaterialPageRoute(
                    builder: (_) => Filterpage(initialFilter: initialFilter),
                  ),
                );
                if (result != null) captured.add(result);
              },
              child: const Text('open filters'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open filters'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('applying selections returns a populated PTFilter', (
    tester,
  ) async {
    final captured = <PTFilter>[];
    await _openFilterPage(tester, captured);

    await tester.tap(find.text('Male'));
    await tester.pump();
    await tester.tap(find.text('1-5 years'));
    await tester.pump();
    await tester.tap(find.byType(Switch).first); // top rated
    await tester.pump();

    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(captured, hasLength(1));
    expect(captured.single.genders, {PTFilter.genderMale});
    expect(captured.single.experienceRanges, {PTExperienceRange.junior});
    expect(captured.single.topRatedOnly, isTrue);
    expect(captured.single.minAge, isNull);
    expect(captured.single.maxAge, isNull);
  });

  testWidgets('age is only applied when its switch is on', (tester) async {
    final captured = <PTFilter>[];
    await _openFilterPage(tester, captured);

    expect(find.byType(RangeSlider), findsNothing);

    await tester.tap(find.byType(Switch).at(1)); // age
    await tester.pumpAndSettle();

    expect(find.byType(RangeSlider), findsOneWidget);

    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(captured.single.minAge, 18);
    expect(captured.single.maxAge, 65);
  });

  testWidgets('initial filter preselects controls', (tester) async {
    final captured = <PTFilter>[];
    await _openFilterPage(
      tester,
      captured,
      initialFilter: const PTFilter(
        genders: {PTFilter.genderMale},
        minAge: 25,
        maxAge: 35,
      ),
    );

    final maleChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Male'),
    );
    expect(maleChip.selected, isTrue);
    expect(find.byType(RangeSlider), findsOneWidget);
    expect(find.text('25 years'), findsOneWidget);
    expect(find.text('35 years'), findsOneWidget);
  });

  testWidgets('reset clears every control', (tester) async {
    final captured = <PTFilter>[];
    await _openFilterPage(
      tester,
      captured,
      initialFilter: const PTFilter(
        genders: {PTFilter.genderMale},
        experienceRanges: {PTExperienceRange.senior},
        topRatedOnly: true,
        minAge: 30,
        maxAge: 40,
      ),
    );

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    final maleChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'Male'),
    );
    final seniorChip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, '10+ years'),
    );
    expect(maleChip.selected, isFalse);
    expect(seniorChip.selected, isFalse);
    expect(find.byType(RangeSlider), findsNothing);

    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(captured.single, const PTFilter());
  });
}
