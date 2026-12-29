import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/UI/on_train_calendar.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/UI/user_avatar.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/data/object/booking.dart';
import 'package:ontrain/feature/PTDisplay/favorites_page.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/notifications_page.dart';
import 'package:ontrain/feature/book/yoursessionpage.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/feature/specialties/specialtiesScreen.dart';
import 'package:ontrain/model/stateEnum.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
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
                              child: const Column(
                                children: [
                                  _HomeTopBar(),
                                  SizedBox(height: 14),
                                  _HomeCategories(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Expanded(child: HomeCalendar()),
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
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        GlassIconButton(
          icon: Icons.search_rounded,
          tooltip: MaterialLocalizations.of(context).searchFieldLabel,
          onTap: () {},
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const _NotificationBell(),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n.homeGreeting,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.tealDeep,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Consumer<AuthController>(
                      builder: (context, authController, child) {
                        return Text(
                          authController.user?.name ?? l10n.homeLoading,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.gray900,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _HomeAvatar(),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ProfilePage(isMainScreen: false),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppGradients.brand,
          boxShadow: [
            BoxShadow(
              color: AppColors.aquaTeal.withValues(alpha: 0.32),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: UserAvatar(
          radius: 21,
          avatarUrl: user?.avatarUrl,
          gender: user?.gender,
        ),
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationController>(
      builder: (context, controller, child) {
        final unread = controller.unreadCount;
        final l10n = context.l10n;
        return Tooltip(
          message: unread > 0
              ? l10n.notificationsTooltipUnread('$unread')
              : l10n.notificationsTooltip,
          child: Material(
            color: Colors.transparent,
            child: Ink(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.light.withValues(alpha: 0.82),
                    AppColors.light.withValues(alpha: 0.48),
                  ],
                ),
                border: Border.all(
                  color: AppColors.light.withValues(alpha: 0.85),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.aquaTeal.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const NotificationsPage(),
                  ),
                ),
                child: Center(
                  child: Badge(
                    label: Text(unread > 9 ? '9+' : '$unread'),
                    isLabelVisible: unread > 0,
                    child: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.gray800,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeCategories extends StatelessWidget {
  const _HomeCategories();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <({String title, IconData ico, VoidCallback onCall})>[
      (
        title: l10n.homeCategoryFavorite,
        ico: Icons.favorite_rounded,
        onCall: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const FavoritesPage()),
        ),
      ),
      (
        title: l10n.homeCategoryPt,
        ico: Icons.person_rounded,
        onCall: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const PTListpage(isSubPage: true),
          ),
        ),
      ),
      (title: l10n.homeCategoryGym, ico: Icons.map_rounded, onCall: () {}),
      (
        title: l10n.homeCategorySpecialties,
        ico: Icons.school_rounded,
        onCall: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SpecialtiesScreen()),
        ),
      ),
      (
        title: l10n.homeCategoryRecords,
        ico: Icons.receipt_long_rounded,
        onCall: () {},
      ),
    ];

    return GlassSurface(
      borderRadius: 26,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  gradient: AppGradients.brand,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.homeCategory,
                style: const TextStyle(
                  color: AppColors.tealDeep,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              const minTileWidth = 72.0;
              final width = constraints.maxWidth;
              final fitsAll =
                  width >=
                  minTileWidth * items.length + gap * (items.length - 1);
              final fitsThree = width >= minTileWidth * 3 + gap * 2;
              Widget tileAt(int index, double tileWidth) {
                final item = items[index];
                return SizedBox(
                  width: tileWidth,
                  child: CateBtn(
                    title: item.title,
                    ico: item.ico,
                    onCall: item.onCall,
                  ),
                );
              }

              if (fitsAll) {
                final tileWidth =
                    (width - gap * (items.length - 1)) / items.length;
                return Row(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      tileAt(i, tileWidth),
                    ],
                  ],
                );
              }
              if (fitsThree) {
                final tileWidth = (width - gap * 2) / 3;
                return Wrap(
                  alignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < items.length; i++) tileAt(i, tileWidth),
                  ],
                );
              }
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(width: gap),
                      tileAt(i, 78),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class CateBtn extends StatelessWidget {
  const CateBtn({
    super.key,
    required this.onCall,
    required this.title,
    required this.ico,
  });

  final VoidCallback onCall;
  final String title;
  final IconData ico;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onCall,
          borderRadius: BorderRadius.circular(18),
          splashColor: AppColors.aquaTeal.withValues(alpha: 0.12),
          highlightColor: AppColors.aquaTeal.withValues(alpha: 0.06),
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.light.withValues(alpha: 0.72),
                  AppColors.light.withValues(alpha: 0.38),
                ],
              ),
              border: Border.all(
                color: AppColors.light.withValues(alpha: 0.82),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.aquaTeal.withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.aquaTeal.withValues(alpha: 0.16),
                    border: Border.all(
                      color: AppColors.light.withValues(alpha: 0.85),
                      width: 1,
                    ),
                  ),
                  child: Icon(ico, color: AppColors.tealDeep, size: 18),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.gray800,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomeCalendar extends StatefulWidget {
  const HomeCalendar({super.key});

  @override
  State<HomeCalendar> createState() => _HomeCalendarState();
}

class _HomeCalendarState extends State<HomeCalendar> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  late DateTime _focusedDay;
  late DateTime _selectedDay;
  AuthController? _authController;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _focusedDay = today;
    _selectedDay = today;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authController = context.read<AuthController>();
      _authController = authController;
      authController.addListener(_handleAuthChanged);
      _loadSessionsIfNeeded();
    });
  }

  void _handleAuthChanged() => _loadSessionsIfNeeded();

  /// Loads the signed-in user's sessions once the profile is available. The
  /// controller deduplicates this with the Sessions tab.
  void _loadSessionsIfNeeded() {
    if (!mounted) return;
    context.read<Bookingcontroller>().ensureSessionsLoaded();
  }

  @override
  void dispose() {
    _authController?.removeListener(_handleAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = context.watch<Bookingcontroller>();
    final isPt = context.select<AuthController, bool>(
      (authController) => authController.user?.role == UserRole.pt,
    );
    final bookings = controller.sessionBookings;
    final selectedDayBookings =
        bookings
            .where((booking) => isSameDay(booking.startAt, _selectedDay))
            .toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));

    final calendar = GlassSurface(
      borderRadius: 26,
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: OnTrainCalendar(
        focusedDay: _focusedDay,
        selectedDay: _selectedDay,
        eventLoader: (day) => bookings
            .where((booking) => isSameDay(booking.startAt, day))
            .toList(),
        onDaySelected: (selectedDay, focusedDay) {
          if (!isSameDay(_selectedDay, selectedDay) ||
              !isSameDay(_focusedDay, focusedDay)) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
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
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = AppLayout.isWide(constraints);
        final horizontal = AppLayout.horizontalPadding(constraints.maxWidth);

        if (wide) {
          // Laptop layout: calendar on the left, selected day's sessions on the
          // right so the whole day fits without scrolling past the calendar.
          return Padding(
            padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(child: calendar),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 4,
                  child: _buildDaySessions(
                    controller: controller,
                    bookings: selectedDayBookings,
                    isPt: isPt,
                    l10n: l10n,
                    horizontalPadding: 0,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontal),
              child: calendar,
            ),
            Expanded(
              child: _buildDaySessions(
                controller: controller,
                bookings: selectedDayBookings,
                isPt: isPt,
                l10n: l10n,
                horizontalPadding: horizontal,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDaySessions({
    required Bookingcontroller controller,
    required List<Booking> bookings,
    required bool isPt,
    required AppLocalizations l10n,
    required double horizontalPadding,
  }) {
    if (bookings.isEmpty && controller.state == ViewState.loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.tealDeep),
      );
    }
    if (bookings.isEmpty && controller.state == ViewState.error) {
      return _DayMessage(message: l10n.homeCalendarError);
    }
    if (bookings.isEmpty) {
      return _DayMessage(message: l10n.homeCalendarEmpty);
    }
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 20;
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        horizontalPadding,
        10,
        horizontalPadding,
        bottomPadding,
      ),
      itemCount: bookings.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _HomeSessionTile(booking: bookings[index], isPt: isPt),
    );
  }
}

class _DayMessage extends StatelessWidget {
  const _DayMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: GlassSurface(
          borderRadius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.gray700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeSessionTile extends StatelessWidget {
  const _HomeSessionTile({required this.booking, required this.isPt});

  final Booking booking;
  final bool isPt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pt = booking.pt;
    final client = booking.client;
    final counterpart = isPt
        ? l10n.sessionClientPrefix(client?.name ?? l10n.roleClient)
        : l10n.sessionPtPrefix(pt?.name ?? l10n.commonPersonalTrainer);
    final subtitle = isPt
        ? (client?.email.trim() ?? '')
        : (pt?.headline.trim() ?? '');
    final timeRange =
        '${DateFormat('HH:mm').format(booking.startAt)} - '
        '${DateFormat('HH:mm').format(booking.endAt)}';

    return GlassSurface(
      borderRadius: 20,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          splashColor: AppColors.aquaTeal.withValues(alpha: 0.10),
          highlightColor: AppColors.aquaTeal.withValues(alpha: 0.05),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => YourSessionPage(booking: booking),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeRange,
                        style: const TextStyle(
                          color: AppColors.tealDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        counterpart,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.gray900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.gray600,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusChip(
                  label: booking.status.label(l10n),
                  color: booking.status.color,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
