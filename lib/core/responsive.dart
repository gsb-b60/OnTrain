import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Width breakpoints used to adapt the UI to phones, tablets and laptops.
class AppBreakpoints {
  const AppBreakpoints._();

  /// Phones are narrower than this.
  static const double phone = 600;

  /// Inner pages switch to laptop / multi-column layouts from this width.
  ///
  /// It sits between [phone] and [laptop] because the side navigation
  /// consumes part of the window width on laptop-sized screens.
  static const double wideContent = 860;

  /// The app shell replaces the bottom bar with a side navigation from this
  /// width on web and mobile/tablet devices.
  static const double laptop = 1024;

  /// Narrowest window that keeps the desktop side navigation on desktop OSes.
  static const double compactDesktop = 760;

  /// Wide desktop monitors, where generous outer padding is welcome.
  static const double desktop = 1440;

  /// Whether the shell should show the desktop side navigation instead of the
  /// mobile bottom bar.
  ///
  /// Desktop apps (Windows, macOS, Linux) get the side navigation down to a
  /// compact window; web and mobile use it once the window reaches [laptop].
  static bool usesSideNavigation(double width) {
    if (width >= laptop) return true;
    final desktopPlatform =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.macOS ||
            defaultTargetPlatform == TargetPlatform.linux);
    return desktopPlatform && width >= compactDesktop;
  }
}

/// Shared sizing helpers for responsive page layouts.
class AppLayout {
  const AppLayout._();

  /// Maximum width of primary content columns on laptop/desktop screens.
  static const double contentMaxWidth = 1180;

  /// Maximum width for secondary / detail pages (forms, lists, details).
  static const double detailMaxWidth = 920;

  /// Whether a layout constraint is wide enough for a laptop layout.
  static bool isWide(BoxConstraints constraints) =>
      constraints.maxWidth >= AppBreakpoints.wideContent;

  /// Horizontal page padding: unchanged on phones/tablets, roomier on laptops.
  static double horizontalPadding(double width) {
    if (width >= AppBreakpoints.wideContent) return 28;
    return 20;
  }
}

/// Caps and centers page content on wide screens.
///
/// On phones and narrow tablets the content simply fills the available width,
/// so compact layouts are unchanged.
class ResponsiveContent extends StatelessWidget {
  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = AppLayout.detailMaxWidth,
    this.fillHeight = false,
  });

  final Widget child;
  final double maxWidth;

  /// Whether the child should stretch to the full available height.
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          height: fillHeight ? double.infinity : null,
          child: child,
        ),
      ),
    );
  }
}
