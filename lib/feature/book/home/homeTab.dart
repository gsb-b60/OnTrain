import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/on_train_calendar.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/data/object/ptSession.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/notifications_page.dart';
import 'package:ontrain/feature/book/yoursessionpage.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:ontrain/feature/specialties/specialtiesScreen.dart';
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
                    onCall: () {},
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
        Expanded(child: TableCalendarEx()),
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

class TableCalendarEx extends StatefulWidget {
  const TableCalendarEx({super.key});

  @override
  State<TableCalendarEx> createState() => _TableCalendarExState();
}

class _TableCalendarExState extends State<TableCalendarEx> {
  CalendarFormat _calendarFormat = CalendarFormat.week;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  List<PTSession> ptSessions = [];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        OnTrainCalendar(
          focusedDay: _focusedDay,
          selectedDay: _selectedDay,
          eventLoader: (day) => ptSessions
              .where((session) => isSameDay(session.startTime, day))
              .toList(),
          onDaySelected: (selectedDay, focusedDay) {
            if (!isSameDay(_selectedDay, selectedDay)) {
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
          child: Container(
            child: _selectedDay == null
                ? Center()
                : ListView.builder(
                    itemCount: ptSessions
                        .where(
                          (session) =>
                              isSameDay(session.startTime, _selectedDay!),
                        )
                        .length,
                    itemBuilder: (context, index) {
                      List<PTSession> selectedSessions = ptSessions
                          .where(
                            (session) =>
                                isSameDay(session.startTime, _selectedDay!),
                          )
                          .toList();
                      selectedSessions.sort(
                        (a, b) => a.startTime.compareTo(b.startTime),
                      );
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => YourSessionPage(),
                          ),
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.check_box_outline_blank_outlined,
                            color: AppColors.aquaTeal,
                          ),
                          title: Text(
                            "${DateFormat('H:mm').format(selectedSessions[index].startTime)} - ${DateFormat('H:mm').format(selectedSessions[index].endTime)}  ${DateFormat('dd-MM-yyyy').format(selectedSessions[index].endTime)}",
                          ),
                          subtitle: Text(selectedSessions[index].notes),
                          trailing: Icon(
                            Icons.star_outline,
                            color: AppColors.aquaTeal,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
