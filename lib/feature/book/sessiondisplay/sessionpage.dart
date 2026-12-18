import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/feature/book/cancelsess.dart';
import 'package:ontrain/feature/book/dispute_page.dart';
import 'package:ontrain/feature/book/review.dart';
import 'package:ontrain/feature/book/yoursessionpage.dart';
import 'package:provider/provider.dart';

class SessionPage extends StatefulWidget {
  const SessionPage({super.key});

  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  int pageIndex = 1;
  AuthController? _authController;
  String? _loadedUserKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authController = context.read<AuthController>();
      _authController = authController;
      authController.addListener(_handleAuthChanged);
      _loadSessionsIfNeeded();
    });
  }

  void _handleAuthChanged() => _loadSessionsIfNeeded();

  /// Loads the role-scoped booking list once the signed-in user is available,
  /// so a cold start that resolves the profile after this page mounts still
  /// fills the tabs.
  void _loadSessionsIfNeeded() {
    if (!mounted) return;
    final user = _authController?.user;
    if (user == null) return;
    final userId = user.id;
    if (userId == null) return;
    final userKey = '$userId:${user.role.dbValue}';
    if (_loadedUserKey == userKey) return;
    _loadedUserKey = userKey;
    context.read<Bookingcontroller>().fetchBookingsForCurrentUser();
  }

  @override
  void dispose() {
    _authController?.removeListener(_handleAuthChanged);
    super.dispose();
  }

  void _changePage(int index) {
    setState(() {
      pageIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPt = context.select<AuthController, bool>(
      (authController) => authController.user?.role == UserRole.pt,
    );
    return Scaffold(
      body: Column(
        children: [
          Stack(
            children: [
              Container(
                width: double.infinity,
                height: 85,
                decoration: BoxDecoration(color: AppColors.aquaTeal),
                child: Center(
                  child: Text(
                    l10n.sessionsTitle,
                    style: TextStyle(
                      color: AppColors.light,
                      fontSize: AppSizes.medium,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                bottom: 0,
                right: 4,
                child: Center(
                  child: IconButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const DisputePage(),
                      ),
                    ),
                    tooltip: l10n.disputesTitle,
                    icon: const Icon(Icons.gavel, color: AppColors.light),
                  ),
                ),
              ),
            ],
          ),
          Container(
            margin: EdgeInsets.symmetric(vertical: 10),
            width: double.infinity,
            child: Consumer<Bookingcontroller>(
              builder: (context, controller, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _TabButton(
                      label: l10n.sessionsCompletedTab,
                      count: controller.completed.length,
                      isSelected: pageIndex == 0,
                      onTap: () => _changePage(0),
                    ),
                    _TabButton(
                      label: l10n.sessionsUpcomingTab,
                      count: controller.upcoming.length,
                      isSelected: pageIndex == 1,
                      onTap: () => _changePage(1),
                    ),
                    _TabButton(
                      label: l10n.sessionsCancelledTab,
                      count: controller.cancelled.length,
                      isSelected: pageIndex == 2,
                      onTap: () => _changePage(2),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(
            child: Consumer<Bookingcontroller>(
              builder: (context, controller, child) {
                final lists = [
                  controller.completed,
                  controller.upcoming,
                  controller.cancelled,
                ];
                return lists[pageIndex].isEmpty
                    ? Center(
                        child: Text(
                          _emptyMessage(pageIndex, l10n),
                          style: TextStyle(color: AppColors.gray700),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: lists[pageIndex].length,
                        itemBuilder: (context, index) {
                          final booking = lists[pageIndex][index];
                          return _BookingCard(booking: booking, isPt: isPt);
                        },
                      );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _emptyMessage(int index, AppLocalizations l10n) {
    switch (index) {
      case 0:
        return l10n.sessionsEmptyCompleted;
      case 1:
        return l10n.sessionsEmptyUpcoming;
      case 2:
        return l10n.sessionsEmptyCancelled;
      default:
        return '';
    }
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all(
          isSelected ? AppColors.aquaTeal : AppColors.light,
        ),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.light : AppColors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.light : AppColors.aquaTeal,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                color: isSelected ? AppColors.aquaTeal : AppColors.light,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.isPt});

  final Booking booking;
  final bool isPt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pt = booking.pt;
    final ptName = pt?.name ?? l10n.commonPersonalTrainer;
    final client = booking.client;
    final clientName = client?.name ?? l10n.roleClient;
    final counterpartLabel = isPt
        ? l10n.sessionClientPrefix(clientName)
        : l10n.sessionPtPrefix(ptName);
    final subtitle = isPt
        ? (client?.email.trim() ?? '')
        : (pt?.headline.trim() ?? '');

    return Column(
      children: [
        const Divider(),
        Container(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        counterpartLabel,
                        style: TextStyle(
                          color: AppColors.aquaTeal,
                          fontSize: AppSizes.small,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (subtitle.isNotEmpty) Text(subtitle),
                    ],
                  ),
                  const Spacer(),
                  StatusChip(
                    label: booking.status.label(l10n),
                    color: booking.status.color,
                  ),
                ],
              ),
              Row(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 15),
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.alarm, color: AppColors.aquaTeal),
                        Text(
                          '${DateFormat('EEE dd/MM/yyyy').format(booking.startAt)}  '
                          '${DateFormat('HH:mm').format(booking.startAt)} - '
                          '${DateFormat('HH:mm').format(booking.endAt)}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (!isPt && booking.status == BookingStatus.completed)
                    Container(
                      height: 35,
                      width: 150,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.aquaTeal),
                      ),
                      child: Center(
                        child: Text(
                          l10n.sessionRebook,
                          style: TextStyle(
                            fontSize: AppSizes.small,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  if (!isPt &&
                      booking.status == BookingStatus.completed &&
                      booking.id != null)
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ReviewPage(
                            bookingId: booking.id!,
                            ptId: booking.pt?.id ?? '',
                            ptName: ptName,
                          ),
                        ),
                      ),
                      child: Container(
                        height: 35,
                        width: 150,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.aquaTeal),
                        ),
                        child: Center(
                          child: Text(
                            l10n.sessionReview,
                            style: TextStyle(
                              fontSize: AppSizes.small,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (booking.status == BookingStatus.confirmed ||
                      booking.status == BookingStatus.inProgress)
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              YourSessionPage(booking: booking),
                        ),
                      ),
                      child: Container(
                        height: 35,
                        width: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.aquaTeal),
                        ),
                        child: Center(
                          child: Text(
                            l10n.sessionDetails,
                            style: TextStyle(
                              fontSize: AppSizes.small,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (booking.status == BookingStatus.confirmed ||
                      booking.status == BookingStatus.inProgress)
                    IconButton(
                      onPressed: () {
                        if (booking.id != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  CancelAppoint(bookingId: booking.id!),
                            ),
                          );
                        }
                      },
                      icon: Icon(Icons.cancel, color: AppColors.aquaTeal),
                    ),
                  if (!isPt &&
                      (booking.status == BookingStatus.cancelledByClient ||
                          booking.status == BookingStatus.cancelledByPt))
                    GestureDetector(
                      onTap: () {
                        if (booking.id != null) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ReviewPage(
                                bookingId: booking.id!,
                                ptId: booking.pt?.id ?? '',
                                ptName: ptName,
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        height: 35,
                        width: 300,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.aquaTeal,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            l10n.sessionAddReview,
                            style: TextStyle(
                              fontSize: AppSizes.small,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
