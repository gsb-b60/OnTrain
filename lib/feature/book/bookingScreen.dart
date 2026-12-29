import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/favoriteBtn.dart';
import 'package:ontrain/UI/on_train_calendar.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/object/pt.dart';
import 'package:ontrain/data/object/time_slot.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key, required this.pt});
  final PT pt;

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<Bookingcontroller>().fetchBookingsForPT(widget.pt.id);
      context.read<Bookingcontroller>().fetchServicePackages(widget.pt.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: ResponsiveContent(
        maxWidth: 760,
        fillHeight: true,
        child: Column(
          children: [
            Container(
              margin: EdgeInsets.only(bottom: 40),
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(gradient: AppGradients.brand),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        tooltip: l10n.commonBack,
                        icon: Icon(
                          Icons.arrow_back_ios,
                          color: AppColors.light,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 33,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: AppColors.greyAqua,
                          ),
                          child: Center(
                            child: Text(
                              widget.pt.name,
                              style: TextStyle(
                                color: AppColors.aquaTeal,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      favoriteIconBtn(pt: widget.pt),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<Bookingcontroller>(
                builder: (context, bookingController, child) {
                  return TableCalendarBooking(
                    pt: widget.pt,
                    ptBookings: bookingController.ptBookings,
                    slotsForDate: bookingController.slotsForDate,
                    onDateSelected: (date) {
                      context
                          .read<Bookingcontroller>()
                          .fetchAvailableSlotsForPT(
                            ptId: widget.pt.id,
                            date: date,
                          );
                    },
                    onSlotTap: (slot) async {
                      final bookingController = context
                          .read<Bookingcontroller>();
                      final l10n = context.l10n;
                      final price = slot.servicePackage != null
                          ? (slot.servicePackage!.priceCents / 100)
                                .toStringAsFixed(0)
                          : '?';
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(l10n.bookingConfirmTitle),
                          content: Text(
                            l10n.bookingConfirmMessage(
                              DateFormat('HH:mm').format(slot.startAt),
                              DateFormat('HH:mm').format(slot.endAt),
                              slot.servicePackage?.name ??
                                  l10n.bookingThisPackage,
                              price,
                              DateFormat('dd/MM/yyyy').format(slot.startAt),
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text(l10n.commonCancel),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(l10n.commonConfirm),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true || !context.mounted) return;
                      final ok = await bookingController.createBookingFromSlot(
                        slot.id,
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? l10n.bookingSuccessSnack(
                                    DateFormat('HH:mm').format(slot.startAt),
                                  )
                                : l10n.bookingFailedSnack(
                                    bookingController.error ??
                                        l10n.commonUnknownError,
                                  ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TableCalendarBooking extends StatefulWidget {
  const TableCalendarBooking({
    super.key,
    required this.pt,
    required this.ptBookings,
    required this.slotsForDate,
    required this.onDateSelected,
    required this.onSlotTap,
  });
  final PT pt;
  final List<Booking> ptBookings;
  final List<TimeSlot> slotsForDate;
  final void Function(DateTime) onDateSelected;
  final void Function(TimeSlot) onSlotTap;

  @override
  State<TableCalendarBooking> createState() => _TableCalendarBookingState();
}

class _TableCalendarBookingState extends State<TableCalendarBooking> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  late DateTime _focusedDay;
  DateTime? _selectedDay;

  bool isSlotBooked(TimeSlot slot) {
    return widget.ptBookings.any((session) {
      final start = session.startAt;
      final end = session.endAt;

      if (!isSameDay(start, _selectedDay)) {
        return false;
      }

      return slot.startAt.hour >= start.hour && slot.startAt.hour < end.hour;
    });
  }

  @override
  void initState() {
    _focusedDay = DateTime.now();
    _selectedDay = _focusedDay;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final groupedSlots = <String, List<TimeSlot>>{};
    for (final slot in widget.slotsForDate) {
      final pkgName = slot.servicePackage?.name ?? l10n.bookingGeneralPackage;
      groupedSlots.putIfAbsent(pkgName, () => []).add(slot);
    }

    return Column(
      children: [
        OnTrainCalendar(
          focusedDay: _focusedDay,
          selectedDay: _selectedDay,
          eventLoader: (day) => widget.ptBookings
              .where((session) => isSameDay(session.startAt, day))
              .toList(),
          onDaySelected: (selectedDay, focusedDay) {
            if (!isSameDay(_selectedDay, selectedDay)) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
              widget.onDateSelected(selectedDay);
            }
          },
          onFormatChanged: (format) {
            if (_calendarFormat != format) {
              setState(() {
                _calendarFormat = format;
              });
            }
          },
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
          },
          calendarFormat: _calendarFormat,
        ),
        if (groupedSlots.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.event_busy,
                    size: 64,
                    color: AppColors.aquaTeal.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.bookingSlotsEmpty,
                    style: TextStyle(
                      color: AppColors.gray700,
                      fontSize: AppSizes.medium,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: groupedSlots.entries.map((entry) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          color: AppColors.aquaTeal,
                          fontSize: AppSizes.medium,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: entry.value.map((slot) {
                        final booked = isSlotBooked(slot);
                        return BookingBlock(
                          slot: slot,
                          isBooked: booked,
                          onTap: booked ? null : () => widget.onSlotTap(slot),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class BookingBlock extends StatelessWidget {
  const BookingBlock({
    super.key,
    required this.slot,
    required this.isBooked,
    this.onTap,
  });
  final TimeSlot slot;
  final bool isBooked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pkg = slot.servicePackage;
    final priceText = pkg != null
        ? l10n.vndAmount((pkg.priceCents / 100).toStringAsFixed(0))
        : '';
    final durationText = l10n.bookingDurationMinutes('${slot.durationMinutes}');

    return Material(
      child: InkWell(
        onTap: isBooked ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 140,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isBooked ? AppColors.light : AppColors.aquaTeal,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isBooked ? AppColors.greyAqua : AppColors.aquaTeal,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${DateFormat('HH:mm').format(slot.startAt)} - ${DateFormat('HH:mm').format(slot.endAt)}',
                style: TextStyle(
                  color: isBooked ? AppColors.aquaTeal : AppColors.light,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              if (priceText.isNotEmpty)
                Text(
                  priceText,
                  style: TextStyle(
                    color: isBooked ? AppColors.gray700 : AppColors.light,
                    fontSize: 12,
                  ),
                ),
              Text(
                durationText,
                style: TextStyle(
                  color: isBooked
                      ? AppColors.gray500
                      : AppColors.light.withValues(alpha: 0.8),
                  fontSize: 11,
                ),
              ),
              if (isBooked)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.bookingBooked,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
