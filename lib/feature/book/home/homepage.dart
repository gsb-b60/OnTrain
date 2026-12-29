import 'package:flutter/material.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/UI/glass.dart';
import 'package:ontrain/UI/glass_bottom_nav.dart';
import 'package:ontrain/UI/glass_side_nav.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/controller/notificationController.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/responsive.dart';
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

  void _selectPage(int index) {
    setState(() {
      currentPageIndex = index;
    });
  }

  String _badgeText(int unreadCount) => unreadCount > 9 ? '9+' : '$unreadCount';

  /// Floating glass bottom bar used on phones and narrow tablets.
  Widget _buildBottomNav(AppLocalizations l10n, int unreadCount) {
    return GlassBottomNav(
      selectedIndex: currentPageIndex,
      onDestinationSelected: _selectPage,
      destinations: [
        NavigationDestination(
          selectedIcon: const Icon(
            Icons.home_rounded,
            color: AppColors.tealDeep,
          ),
          icon: const Icon(Icons.home_outlined, color: AppColors.gray600),
          label: l10n.navHome,
        ),
        NavigationDestination(
          selectedIcon: const Icon(
            Icons.person_search,
            color: AppColors.tealDeep,
          ),
          icon: const Icon(
            Icons.person_search_outlined,
            color: AppColors.gray600,
          ),
          label: l10n.navFindPt,
        ),
        NavigationDestination(
          selectedIcon: Badge(
            isLabelVisible: false, // we handle visibility manually
            child: Icon(Icons.calendar_month, color: AppColors.tealDeep),
          ),
          icon: Badge(
            label: Text(_badgeText(unreadCount)),
            isLabelVisible: unreadCount > 0,
            child: const Icon(
              Icons.calendar_month_outlined,
              color: AppColors.gray600,
            ),
          ),
          label: l10n.navSessions,
        ),
        NavigationDestination(
          selectedIcon: const Icon(Icons.person, color: AppColors.tealDeep),
          icon: const Icon(Icons.person_outline, color: AppColors.gray600),
          label: l10n.navProfile,
        ),
      ],
    );
  }

  /// Desktop side navigation used on laptop and desktop windows.
  Widget _buildSideNav(AppLocalizations l10n, int unreadCount) {
    return GlassSideNav(
      title: l10n.appTitle,
      selectedIndex: currentPageIndex,
      onDestinationSelected: _selectPage,
      destinations: [
        GlassSideNavDestination(
          label: l10n.navHome,
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
        ),
        GlassSideNavDestination(
          label: l10n.navFindPt,
          icon: Icons.person_search_outlined,
          selectedIcon: Icons.person_search,
        ),
        GlassSideNavDestination(
          label: l10n.navSessions,
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month,
          badgeLabel: unreadCount > 0 ? _badgeText(unreadCount) : null,
        ),
        GlassSideNavDestination(
          label: l10n.navProfile,
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
        ),
      ],
      footer: const _SideNavProfile(),
    );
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
    final body = IndexedStack(index: currentPageIndex, children: pages);

    return LayoutBuilder(
      builder: (context, constraints) {
        final usesSideNav = AppBreakpoints.usesSideNavigation(
          constraints.maxWidth,
        );
        if (usesSideNav) {
          return Scaffold(
            backgroundColor: AppColors.greyAqua,
            body: Stack(
              fit: StackFit.expand,
              children: [
                const GlassBackdrop(),
                Row(
                  children: [
                    Consumer<NotificationController>(
                      builder: (context, notificationController, child) {
                        return _buildSideNav(
                          l10n,
                          notificationController.unreadCount,
                        );
                      },
                    ),
                    Expanded(child: body),
                  ],
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.greyAqua,
          extendBody: true,
          bottomNavigationBar: Consumer<NotificationController>(
            builder: (context, notificationController, child) {
              return _buildBottomNav(l10n, notificationController.unreadCount);
            },
          ),
          body: body,
        );
      },
    );
  }
}

/// Signed-in user card pinned to the bottom of the desktop side navigation.
class _SideNavProfile extends StatelessWidget {
  const _SideNavProfile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthController>().user;
    final fullName = user?.fullName.trim() ?? '';
    final displayName = fullName.isEmpty ? l10n.profileUnknownUser : fullName;
    final roleLabel = user?.role.label(l10n) ?? '';
    final initial = displayName.trim().isEmpty
        ? '?'
        : displayName.trim().substring(0, 1).toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.light.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.light.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppGradients.brand,
              border: Border.all(
                color: AppColors.light.withValues(alpha: 0.85),
                width: 1.4,
              ),
            ),
            child: Text(
              initial,
              style: const TextStyle(
                color: AppColors.light,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.tealDeep,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (roleLabel.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    roleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.gray600,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
