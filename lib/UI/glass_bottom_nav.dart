import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

/// Floating frosted-glass dock used as the main bottom navigation bar.
///
/// The dock intentionally stays transparent around its rounded pill so tab
/// content (extended behind it via `Scaffold.extendBody`) shows through the
/// blurred glass.
class GlassBottomNav extends StatelessWidget {
  const GlassBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.height = 72,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> destinations;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(30);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.aquaTeal.withValues(alpha: 0.24),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                  BoxShadow(
                    color: AppColors.gray900.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: radius,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.light.withValues(alpha: 0.84),
                          AppColors.light.withValues(alpha: 0.50),
                          AppColors.greyAqua.withValues(alpha: 0.62),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                      border: Border.all(
                        color: AppColors.light.withValues(alpha: 0.82),
                        width: 1.2,
                      ),
                    ),
                    child: NavigationBar(
                      height: height,
                      backgroundColor: Colors.transparent,
                      surfaceTintColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onDestinationSelected,
                      labelBehavior:
                          NavigationDestinationLabelBehavior.alwaysShow,
                      indicatorColor: AppColors.aquaTeal.withValues(
                        alpha: 0.24,
                      ),
                      indicatorShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: AppColors.light.withValues(alpha: 0.80),
                          width: 1,
                        ),
                      ),
                      labelTextStyle: WidgetStateProperty.resolveWith((states) {
                        final selected = states.contains(WidgetState.selected);
                        return TextStyle(
                          color: selected
                              ? AppColors.tealDeep
                              : AppColors.gray700,
                          fontSize: 11.5,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          letterSpacing: 0.1,
                        );
                      }),
                      destinations: destinations,
                    ),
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
