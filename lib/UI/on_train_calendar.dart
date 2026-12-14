import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:table_calendar/table_calendar.dart';

/// Shared look and interaction shell for the trainer calendars.
///
/// Screens only supply the events and the selected/focused day; marker, header
/// and day styling live here so the home and booking calendars cannot drift
/// apart again.
class OnTrainCalendar extends StatelessWidget {
  const OnTrainCalendar({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.eventLoader,
    required this.onDaySelected,
    required this.onFormatChanged,
    required this.onPageChanged,
    this.calendarFormat = CalendarFormat.week,
  });

  /// First and last days the calendar may page to.
  static final DateTime firstDay = DateTime.utc(2010, 10, 16);
  static final DateTime lastDay = DateTime.utc(2030, 3, 14);

  final DateTime focusedDay;
  final DateTime? selectedDay;
  final List<Object?> Function(DateTime day) eventLoader;
  final void Function(DateTime selectedDay, DateTime focusedDay) onDaySelected;
  final void Function(CalendarFormat format) onFormatChanged;
  final void Function(DateTime focusedDay) onPageChanged;
  final CalendarFormat calendarFormat;

  @override
  Widget build(BuildContext context) {
    return TableCalendar(
      eventLoader: eventLoader,
      startingDayOfWeek: StartingDayOfWeek.monday,
      weekNumbersVisible: true,
      calendarStyle: CalendarStyle(
        markerDecoration: BoxDecoration(
          color: AppColors.aquaTeal,
          shape: BoxShape.circle,
        ),
        markerSize: 6,
        todayDecoration: BoxDecoration(
          color: AppColors.mintLight,
          shape: BoxShape.circle,
        ),
        selectedDecoration: BoxDecoration(
          color: AppColors.aquaTeal,
          shape: BoxShape.circle,
        ),
        defaultTextStyle: TextStyle(color: AppColors.black),
        weekendTextStyle: TextStyle(color: AppColors.aquaTeal),
        outsideTextStyle: TextStyle(color: Colors.grey),
      ),
      headerStyle: HeaderStyle(
        formatButtonShowsNext: false,
        formatButtonVisible: true,
        titleCentered: true,
        titleTextStyle: TextStyle(
          color: AppColors.aquaTeal,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
        leftChevronIcon: Icon(Icons.chevron_left, color: AppColors.aquaTeal),
        rightChevronIcon: Icon(Icons.chevron_right, color: AppColors.aquaTeal),
        decoration: BoxDecoration(),
      ),
      headerVisible: true,
      focusedDay: focusedDay,
      firstDay: firstDay,
      lastDay: lastDay,
      selectedDayPredicate: (day) => isSameDay(selectedDay, day),
      calendarFormat: calendarFormat,
      onDaySelected: onDaySelected,
      onFormatChanged: onFormatChanged,
      onPageChanged: onPageChanged,
    );
  }
}
