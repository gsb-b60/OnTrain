import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/UI/on_train_calendar.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:table_calendar/table_calendar.dart';

Widget _app({
  required List<Object?> Function(DateTime day) eventLoader,
  required void Function(DateTime selectedDay, DateTime focusedDay)
  onDaySelected,
}) {
  return MaterialApp(
    home: Scaffold(
      body: OnTrainCalendar(
        focusedDay: DateTime(2026, 12, 14),
        selectedDay: DateTime(2026, 12, 14),
        eventLoader: eventLoader,
        onDaySelected: onDaySelected,
        onFormatChanged: (_) {},
        onPageChanged: (_) {},
      ),
    ),
  );
}

TableCalendar<Object?> _calendar(WidgetTester tester) {
  return tester.widget<TableCalendar<Object?>>(
    find.byType(TableCalendar<Object?>),
  );
}

void main() {
  testWidgets('renders the shared brand styling', (tester) async {
    await tester.pumpWidget(
      _app(eventLoader: (_) => const [], onDaySelected: (_, _) {}),
    );

    final calendar = _calendar(tester);
    expect(calendar.startingDayOfWeek, StartingDayOfWeek.monday);
    expect(calendar.weekNumbersVisible, isTrue);
    expect(
      calendar.calendarStyle.markerDecoration,
      isA<BoxDecoration>().having(
        (decoration) => decoration.color,
        'marker colour',
        AppColors.aquaTeal,
      ),
    );
    expect(
      calendar.calendarStyle.todayDecoration,
      isA<BoxDecoration>().having(
        (decoration) => decoration.color,
        'today colour',
        AppColors.mintLight,
      ),
    );
    expect(
      calendar.calendarStyle.selectedDecoration,
      isA<BoxDecoration>().having(
        (decoration) => decoration.color,
        'selected colour',
        AppColors.aquaTeal,
      ),
    );
    expect(calendar.headerStyle.titleTextStyle.color, AppColors.tealDeep);
    expect(calendar.calendarStyle.weekendTextStyle.color, AppColors.tealDeep);
  });

  testWidgets('forwards the event loader and selected-day predicate', (
    tester,
  ) async {
    final event = Object();
    await tester.pumpWidget(
      _app(eventLoader: (day) => [event], onDaySelected: (_, _) {}),
    );

    final calendar = _calendar(tester);
    expect(calendar.eventLoader!(DateTime(2026, 12, 14)), [event]);
    expect(calendar.selectedDayPredicate!(DateTime(2026, 12, 14)), isTrue);
    expect(calendar.selectedDayPredicate!(DateTime(2026, 12, 15)), isFalse);
  });

  testWidgets('reports the tapped day to the screen', (tester) async {
    DateTime? selected;
    await tester.pumpWidget(
      _app(
        eventLoader: (_) => const [],
        onDaySelected: (day, _) => selected = day,
      ),
    );

    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();

    expect(selected, DateTime.utc(2026, 12, 15));
  });
}
