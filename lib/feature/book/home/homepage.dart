import 'package:flutter/material.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/feature/PTDisplay/ptlistpage.dart';
import 'package:ontrain/feature/book/home/homeTab.dart';
import 'package:ontrain/feature/book/sessiondisplay/sessionpage.dart';
import 'package:ontrain/feature/profile/profilepage.dart';
import 'package:provider/provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int currentPageIndex = 0;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        // Realtime does not replay events missed while the socket was down.
        context.read<NotificationController>().refresh();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthController>().getCurrentUserData();
      context.read<NotificationController>().fetchNotifications();
      context.read<NotificationController>().fetchUnreadCount();
    });
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final List<Widget> pages = [
      const HomeTab(),
      const PTListpage(),
      const SessionPage(),
      const ProfilePage(isMainScreen: true),
    ];

    return Scaffold(
      bottomNavigationBar: Consumer<NotificationController>(
        builder: (context, notificationController, child) {
          return NavigationBar(
            selectedIndex: currentPageIndex,
            onDestinationSelected: (int index) {
              setState(() {
                currentPageIndex = index;
              });
            },
            indicatorColor: AppColors.aquaTeal,
            destinations: [
              NavigationDestination(
                selectedIcon: const Icon(Icons.home),
                icon: const Icon(Icons.home_outlined),
                label: l10n.navHome,
              ),
              NavigationDestination(
                selectedIcon: const Icon(Icons.person_search),
                icon: const Icon(Icons.person_search_outlined),
                label: l10n.navFindPt,
              ),
              NavigationDestination(
                selectedIcon: Badge(
                  isLabelVisible: false, // we handle visibility manually
                  child: Icon(Icons.calendar_month),
                ),
                icon: Badge(
                  label: Text(
                    notificationController.unreadCount > 9
                        ? '9+'
                        : notificationController.unreadCount.toString(),
                  ),
                  isLabelVisible: notificationController.unreadCount > 0,
                  child: const Icon(Icons.calendar_month_outlined),
                ),
                label: l10n.navSessions,
              ),
              NavigationDestination(
                selectedIcon: const Icon(Icons.person),
                icon: const Icon(Icons.person_outline),
                label: l10n.navProfile,
              ),
            ],
          );
        },
      ),
      body: IndexedStack(index: currentPageIndex, children: pages),
    );
  }
}
