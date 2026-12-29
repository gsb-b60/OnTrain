import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

/// One destination in the desktop [GlassSideNav].
class GlassSideNavDestination {
  const GlassSideNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeLabel,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  /// Optional count shown as a pill on the right (e.g. unread notifications).
  final String? badgeLabel;
}

/// Frosted-glass side navigation used by the laptop/desktop shell.
///
/// Unlike the mobile bottom bar, it shows the brand header, full destination
/// labels and the signed-in user card, giving desktop windows their own
/// persistent layout.
class GlassSideNav extends StatelessWidget {
  const GlassSideNav({
    super.key,
    required this.title,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.footer,
    this.width = 224,
  });

  final String title;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<GlassSideNavDestination> destinations;

  /// Optional widget pinned to the bottom of the sidebar (user card).
  final Widget? footer;
  final double width;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);
    return SafeArea(
      right: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
        child: SizedBox(
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: AppColors.aquaTeal.withValues(alpha: 0.24),
                  blurRadius: 28,
                  offset: const Offset(8, 12),
                ),
                BoxShadow(
                  color: AppColors.gray900.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(2, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.light.withValues(alpha: 0.86),
                        AppColors.light.withValues(alpha: 0.54),
                        AppColors.greyAqua.withValues(alpha: 0.64),
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                    border: Border.all(
                      color: AppColors.light.withValues(alpha: 0.84),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.light,
                                border: Border.all(
                                  color: AppColors.light.withValues(alpha: 0.9),
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.aquaTeal.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                  'assets/logo/onTrainLogoTrans.png',
                                  fit: BoxFit.cover,
                                  semanticLabel: title,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.tealDeep,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          height: 1,
                          color: AppColors.aquaTeal.withValues(alpha: 0.18),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            for (var i = 0; i < destinations.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: _GlassSideNavItem(
                                  key: ValueKey('side-nav-$i'),
                                  destination: destinations[i],
                                  selected: i == selectedIndex,
                                  onTap: () => onDestinationSelected(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (footer != null) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            height: 1,
                            color: AppColors.aquaTeal.withValues(alpha: 0.18),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(12),
                          child: footer!,
                        ),
                      ],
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

class _GlassSideNavItem extends StatelessWidget {
  const _GlassSideNavItem({
    super.key,
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final GlassSideNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: AppColors.aquaTeal.withValues(alpha: 0.14),
          highlightColor: AppColors.aquaTeal.withValues(alpha: 0.07),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: selected ? AppGradients.brand : null,
              color: selected ? null : AppColors.light.withValues(alpha: 0.0),
              border: Border.all(
                color: selected
                    ? AppColors.light.withValues(alpha: 0.55)
                    : AppColors.light.withValues(alpha: 0.0),
                width: 1,
              ),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: AppColors.aquaTeal.withValues(alpha: 0.32),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 22,
                  color: selected ? AppColors.light : AppColors.gray600,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? AppColors.light : AppColors.gray700,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
                if (destination.badgeLabel != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.light.withValues(alpha: 0.28)
                          : AppColors.aquaTeal.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.light.withValues(alpha: 0.35)
                            : AppColors.aquaTeal.withValues(alpha: 0.28),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      destination.badgeLabel!,
                      style: TextStyle(
                        color: selected ? AppColors.light : AppColors.tealDeep,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
