import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/on_train_calendar.dart';
import 'package:ontrain/UI/statusChip.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/bookingController.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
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
    final l10n = context.l10n;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(23.0),
          child: Column(
            children: [
              Row(
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        onPressed: () {},
                        icon: Icon(Icons.search),
                      ),
                    ],
                  ),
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
                                style: TextStyle(color: AppColors.aquaTeal),
                              ),
                              Consumer<AuthController>(
                                builder: (context, authController, child) {
                                  return Text(
                                    authController.user?.name ??
                                        l10n.homeLoading,
                                    overflow: TextOverflow.ellipsis,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ProfilePage(isMainScreen: false),
                            ),
                          ),
                          child: CircleAvatar(
                            backgroundImage: AssetImage(
                              "assets/PXL_20251014_011048644~2.jpg",
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    l10n.homeCategory,
                    style: TextStyle(
                      color: AppColors.aquaTeal,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              Divider(thickness: 1),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  CateBtn(
                    title: l10n.homeCategoryFavorite,
                    ico: Icons.favorite,
                    onCall: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const FavoritesPage(),
                        ),
                      );
                    },
                  ),
                  CateBtn(
                    title: l10n.homeCategoryPt,
                    ico: Icons.person,
                    onCall: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const PTListpage(isSubPage: true),
                        ),
                      );
                    },
                  ),
                  CateBtn(
                    title: l10n.homeCategoryGym,
                    ico: Icons.map,
                    onCall: () {},
                  ),
                  CateBtn(
                    title: l10n.homeCategorySpecialties,
                    ico: Icons.school,
                    onCall: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const SpecialtiesScreen(),
                        ),
                      );
                    },
                  ),
                  CateBtn(
                    title: l10n.homeCategoryRecords,
                    ico: Icons.receipt_long,
                    onCall: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(child: HomeCalendar()),
      ],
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
        return IconButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NotificationsPage()),
          ),
          tooltip: unread > 0
              ? l10n.notificationsTooltipUnread('$unread')
              : l10n.notificationsTooltip,
          icon: Badge(
            label: Text(unread > 9 ? '9+' : '$unread'),
            isLabelVisible: unread > 0,
            child: const Icon(
              Icons.notifications_outlined,
              color: AppColors.aquaTeal,
            ),
          ),
        );
      },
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
    return GestureDetector(
      onTap: () => {onCall()},
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(5),
            child: Icon(ico, color: AppColors.aquaTeal),
          ),
          Text(title, style: TextStyle(color: AppColors.aquaTeal)),
        ],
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

    return Column(
      children: [
        OnTrainCalendar(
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
        Expanded(
          child: _buildDaySessions(
            controller: controller,
            bookings: selectedDayBookings,
            isPt: isPt,
            l10n: l10n,
          ),
        ),
      ],
    );
  }

  Widget _buildDaySessions({
    required Bookingcontroller controller,
    required List<Booking> bookings,
    required bool isPt,
    required AppLocalizations l10n,
  }) {
    if (bookings.isEmpty && controller.state == ViewState.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (bookings.isEmpty && controller.state == ViewState.error) {
      return Center(
        child: Text(
          l10n.homeCalendarError,
          style: const TextStyle(color: AppColors.gray700),
        ),
      );
    }
    if (bookings.isEmpty) {
      return Center(
        child: Text(
          l10n.homeCalendarEmpty,
          style: const TextStyle(color: AppColors.gray700),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      itemCount: bookings.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) =>
          _HomeSessionTile(booking: bookings[index], isPt: isPt),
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

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => YourSessionPage(booking: booking),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.greyAqua),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timeRange,
                    style: const TextStyle(
                      color: AppColors.aquaTeal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    counterpart,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.gray700,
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
    );
  }
}
