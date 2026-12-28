import 'dart:ui' show ImageFilter;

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
  /// fills the tabs. The controller deduplicates this with the home calendar.
  void _loadSessionsIfNeeded() {
    if (!mounted) return;
    context.read<Bookingcontroller>().ensureSessionsLoaded();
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
          Consumer<Bookingcontroller>(
            builder: (context, controller, child) {
              return _GlassSessionTabs(
                selectedIndex: pageIndex,
                onSelected: _changePage,
                tabs: [
                  _GlassTabData(
                    label: l10n.sessionsCompletedTab,
                    count: controller.completed.length,
                  ),
                  _GlassTabData(
                    label: l10n.sessionsUpcomingTab,
                    count: controller.upcoming.length,
                  ),
                  _GlassTabData(
                    label: l10n.sessionsCancelledTab,
                    count: controller.cancelled.length,
                  ),
                ],
              );
            },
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
                        padding: EdgeInsets.fromLTRB(
                          20,
                          0,
                          20,
                          MediaQuery.paddingOf(context).bottom + 20,
                        ),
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

class _GlassTabData {
  const _GlassTabData({required this.label, required this.count});

  final String label;
  final int count;
}

/// Responsive frosted-glass segmented control for the session status tabs.
///
/// The bar is capped at a comfortable reading width on large screens and
/// stretches to the available width on phones, where the labels and count
/// pills scale down instead of overflowing.
class _GlassSessionTabs extends StatelessWidget {
  const _GlassSessionTabs({
    required this.selectedIndex,
    required this.onSelected,
    required this.tabs,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<_GlassTabData> tabs;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 400;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Soft ambient glow that gives the frosted glass something to
              // blur and tints it with the brand palette.
              Positioned(
                left: compact ? 10 : 18,
                right: compact ? 10 : 18,
                top: -4,
                bottom: -4,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.aquaTeal.withValues(alpha: 0.34),
                          AppColors.mintLight.withValues(alpha: 0.22),
                          AppColors.aquaTeal.withValues(alpha: 0.28),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.light.withValues(alpha: 0.78),
                            AppColors.light.withValues(alpha: 0.46),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.light.withValues(alpha: 0.75),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.aquaTeal.withValues(alpha: 0.18),
                            blurRadius: 22,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < tabs.length; i++)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(left: i == 0 ? 0 : 4),
                                child: _GlassTabButton(
                                  key: ValueKey('session-tab-$i'),
                                  label: tabs[i].label,
                                  count: tabs[i].count,
                                  isSelected: selectedIndex == i,
                                  compact: compact,
                                  onTap: () => onSelected(i),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GlassTabButton extends StatelessWidget {
  const _GlassTabButton({
    super.key,
    required this.label,
    required this.count,
    required this.isSelected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeText = count > 99 ? '99+' : '$count';
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label, $badgeText',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: isSelected ? AppGradients.brand : null,
          color: isSelected ? null : AppColors.light.withValues(alpha: 0.0),
          borderRadius: radius,
          border: Border.all(
            color: isSelected
                ? AppColors.light.withValues(alpha: 0.55)
                : AppColors.light.withValues(alpha: 0.0),
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.aquaTeal.withValues(alpha: 0.36),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            splashColor: AppColors.light.withValues(alpha: 0.24),
            highlightColor: AppColors.light.withValues(alpha: 0.10),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 4 : 8,
                vertical: compact ? 8 : 9,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.light
                              : AppColors.gray700,
                          fontSize: compact ? 12 : 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.1,
                        ),
                      ),
                      SizedBox(width: compact ? 4 : 6),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 5 : 6,
                          vertical: compact ? 1.5 : 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.light.withValues(alpha: 0.28)
                              : AppColors.aquaTeal.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.light.withValues(alpha: 0.35)
                                : AppColors.aquaTeal.withValues(alpha: 0.28),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.light
                                : AppColors.aquaTeal,
                            fontSize: compact ? 10.5 : 11.5,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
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
