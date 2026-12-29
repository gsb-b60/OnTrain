import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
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
      backgroundColor: AppColors.greyAqua,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GlassBackdrop(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = AppLayout.isWide(constraints);
                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: wide ? AppLayout.contentMaxWidth : 640,
                    ),
                    child: SizedBox.expand(
                      child: LayoutBuilder(
                        builder: (context, inner) {
                          final horizontal = AppLayout.horizontalPadding(
                            inner.maxWidth,
                          );
                          return Column(
                            children: [
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontal,
                                  12,
                                  horizontal,
                                  0,
                                ),
                                child: _SessionHeader(
                                  title: l10n.sessionsTitle,
                                  disputesTooltip: l10n.disputesTitle,
                                  onDisputes: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => const DisputePage(),
                                    ),
                                  ),
                                ),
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
                                    if (lists[pageIndex].isEmpty) {
                                      return _EmptySessions(
                                        message: _emptyMessage(pageIndex, l10n),
                                        icon: _emptyIcon(pageIndex),
                                      );
                                    }
                                    return _buildSessionList(
                                      context,
                                      bookings: lists[pageIndex],
                                      isPt: isPt,
                                      wide: wide,
                                      horizontal: horizontal,
                                    );
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionList(
    BuildContext context, {
    required List<Booking> bookings,
    required bool isPt,
    required bool wide,
    required double horizontal,
  }) {
    final bottom = MediaQuery.paddingOf(context).bottom + 24;
    if (!wide) {
      return ListView.separated(
        padding: EdgeInsets.fromLTRB(horizontal, 4, horizontal, bottom),
        itemCount: bookings.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            _BookingCard(booking: bookings[index], isPt: isPt),
      );
    }

    // Laptop layout: cards flow into two or three columns instead of one long
    // phone-width list.
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 16.0;
        final available = constraints.maxWidth - horizontal * 2;
        final columns = available >= 1050 ? 3 : 2;
        final cardWidth = (available - spacing * (columns - 1)) / columns;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontal, 4, horizontal, bottom),
          child: Wrap(
            spacing: spacing,
            runSpacing: spacing,
            children: [
              for (final booking in bookings)
                SizedBox(
                  width: cardWidth,
                  child: _BookingCard(booking: booking, isPt: isPt),
                ),
            ],
          ),
        );
      },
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

  IconData _emptyIcon(int index) {
    switch (index) {
      case 0:
        return Icons.task_alt_rounded;
      case 1:
        return Icons.event_available_rounded;
      default:
        return Icons.event_busy_rounded;
    }
  }
}

class _SessionHeader extends StatelessWidget {
  const _SessionHeader({
    required this.title,
    required this.disputesTooltip,
    required this.onDisputes,
  });

  final String title;
  final String disputesTooltip;
  final VoidCallback onDisputes;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 52),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.gray900,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: GlassIconButton(
              icon: Icons.gavel_rounded,
              tooltip: disputesTooltip,
              onTap: onDisputes,
            ),
          ),
        ],
      ),
    );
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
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
                      borderRadius: BorderRadius.circular(30),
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
                child: GlassSurface(
                  borderRadius: 24,
                  padding: const EdgeInsets.all(6),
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

class _EmptySessions extends StatelessWidget {
  const _EmptySessions({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: GlassSurface(
          borderRadius: 24,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.aquaTeal.withValues(alpha: 0.16),
                  border: Border.all(
                    color: AppColors.light.withValues(alpha: 0.85),
                    width: 1,
                  ),
                ),
                child: Icon(icon, color: AppColors.tealDeep, size: 23),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.gray700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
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
    final counterpartName = isPt ? clientName : ptName;
    final counterpartLabel = isPt
        ? l10n.sessionClientPrefix(clientName)
        : l10n.sessionPtPrefix(ptName);
    final subtitle = isPt
        ? (client?.email.trim() ?? '')
        : (pt?.headline.trim() ?? '');
    final initial = counterpartName.trim().isEmpty
        ? '?'
        : counterpartName.trim().substring(0, 1).toUpperCase();
    final dateLabel = DateFormat('EEE dd/MM/yyyy').format(booking.startAt);
    final timeLabel =
        '${DateFormat('HH:mm').format(booking.startAt)} - '
        '${DateFormat('HH:mm').format(booking.endAt)}';
    final showDetails =
        booking.status == BookingStatus.confirmed ||
        booking.status == BookingStatus.inProgress;
    final showCompletedActions =
        !isPt && booking.status == BookingStatus.completed;
    final showCancelledAction =
        !isPt &&
        (booking.status == BookingStatus.cancelledByClient ||
            booking.status == BookingStatus.cancelledByPt);

    final actions = <Widget>[
      if (showCompletedActions)
        _GlassActionButton(
          label: l10n.sessionRebook,
          icon: Icons.replay_rounded,
          onTap: () {},
        ),
      if (showCompletedActions && booking.id != null)
        _GlassActionButton(
          label: l10n.sessionReview,
          icon: Icons.rate_review_outlined,
          primary: true,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ReviewPage(
                bookingId: booking.id!,
                ptId: booking.pt?.id ?? '',
                ptName: ptName,
                ptAvatarUrl: booking.pt?.avatarUrl,
                ptGender: booking.pt?.gender,
              ),
            ),
          ),
        ),
      if (showDetails)
        _GlassActionButton(
          label: l10n.sessionDetails,
          icon: Icons.event_note_rounded,
          primary: true,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => YourSessionPage(booking: booking),
            ),
          ),
        ),
      if (showDetails)
        _GlassCancelButton(
          tooltip: l10n.cancelTitle,
          onTap: () {
            if (booking.id != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CancelAppoint(bookingId: booking.id!),
                ),
              );
            }
          },
        ),
      if (showCancelledAction)
        _GlassActionButton(
          label: l10n.sessionAddReview,
          icon: Icons.rate_review_outlined,
          primary: true,
          onTap: () {
            if (booking.id != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ReviewPage(
                    bookingId: booking.id!,
                    ptId: booking.pt?.id ?? '',
                    ptName: ptName,
                    ptAvatarUrl: booking.pt?.avatarUrl,
                    ptGender: booking.pt?.gender,
                  ),
                ),
              );
            }
          },
        ),
    ];

    final avatar = Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppGradients.brand,
        border: Border.all(
          color: AppColors.light.withValues(alpha: 0.85),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.aquaTeal.withValues(alpha: 0.26),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Text(
        initial,
        style: const TextStyle(
          color: AppColors.light,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          counterpartLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.tealDeep,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.gray600,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
    final statusChip = StatusChip(
      label: booking.status.label(l10n),
      color: booking.status.color,
    );

    return GlassSurface(
      borderRadius: 24,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 300) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        avatar,
                        const SizedBox(width: 10),
                        Expanded(child: identity),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: statusChip,
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  avatar,
                  const SizedBox(width: 10),
                  Expanded(child: identity),
                  const SizedBox(width: 8),
                  statusChip,
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: AppColors.aquaTeal.withValues(alpha: 0.10),
              border: Border.all(
                color: AppColors.aquaTeal.withValues(alpha: 0.20),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.alarm_rounded,
                  size: 16,
                  color: AppColors.tealDeep,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '$dateLabel  $timeLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.gray800,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: actions,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GlassActionButton extends StatelessWidget {
  const _GlassActionButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.primary = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final foreground = primary ? AppColors.light : AppColors.tealDeep;
    final decoration = primary
        ? BoxDecoration(
            borderRadius: radius,
            gradient: AppGradients.brand,
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.55),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.32),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          )
        : BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.light.withValues(alpha: 0.72),
                AppColors.light.withValues(alpha: 0.40),
              ],
            ),
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.82),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          );

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: decoration,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            splashColor: primary
                ? AppColors.light.withValues(alpha: 0.22)
                : AppColors.aquaTeal.withValues(alpha: 0.12),
            highlightColor: primary
                ? AppColors.light.withValues(alpha: 0.10)
                : AppColors.aquaTeal.withValues(alpha: 0.06),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 16, color: foreground),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassCancelButton extends StatelessWidget {
  const _GlassCancelButton({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.red.withValues(alpha: 0.14),
            border: Border.all(
              color: AppColors.red.withValues(alpha: 0.30),
              width: 1,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: const Icon(Icons.cancel, size: 20, color: AppColors.red),
          ),
        ),
      ),
    );
  }
}
