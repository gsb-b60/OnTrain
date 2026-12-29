import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/UI/user_avatar.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/controller/authControlller.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/enum/userRole.dart';
import 'package:ontrain/feature/PTDisplay/favorites_page.dart';
import 'package:ontrain/feature/PTDisplay/pt_earnings_page.dart';
import 'package:ontrain/feature/auth/authGate.dart';
import 'package:ontrain/feature/profile/updateprofilepage.dart';
import 'package:provider/provider.dart';

class ProfilePage extends StatelessWidget {
  final bool isMainScreen;
  const ProfilePage({super.key, required this.isMainScreen});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final user = context.watch<AuthController>().user;
    final fullName = user?.fullName.trim() ?? '';
    final displayName = fullName.isEmpty ? l10n.profileUnknownUser : fullName;
    final phone = user?.phone?.trim() ?? '';
    final displayPhone = phone.isEmpty ? l10n.profilePhoneNotSet : phone;
    final displayEmail = user?.email ?? '';
    final avatarUrl = user?.avatarUrl;
    final gender = user?.gender;
    final role = user?.role;
    final isPt = role == UserRole.pt;
    final roleLabel = role?.label(l10n);

    final menuItems = <Widget>[
      SettingButton(
        ico: Icons.person,
        title: l10n.profileTitle,
        onCall: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => ProfileUpdatePage()),
          );
        },
      ),
      if (isPt)
        SettingButton(
          ico: Icons.account_balance_wallet,
          title: l10n.profileMyEarnings,
          onCall: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PTEarningsPage()),
            );
          },
        ),
      SettingButton(
        ico: Icons.favorite,
        title: l10n.profileFavorite,
        onCall: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FavoritesPage()),
          );
        },
      ),
      SettingButton(
        ico: Icons.payment,
        title: l10n.profilePayment,
        onCall: () {},
      ),
      SettingButton(
        ico: Icons.privacy_tip,
        title: l10n.profilePrivate,
        onCall: () {},
      ),
      SettingButton(
        ico: Icons.settings,
        title: l10n.profileSettings,
        onCall: () {},
      ),
      SettingButton(
        ico: Icons.question_mark,
        title: l10n.profileHelps,
        onCall: () {},
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.greyAqua,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _ProfileBackdrop(),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = AppLayout.isWide(constraints);
                final horizontal = AppLayout.horizontalPadding(
                  constraints.maxWidth,
                );
                final menuCard = _GlassSurface(
                  child: Column(
                    children: [
                      for (var i = 0; i < menuItems.length; i++) ...[
                        if (i > 0) const _GlassDivider(),
                        menuItems[i],
                      ],
                    ],
                  ),
                );
                final logoutCard = _GlassSurface(
                  child: SettingButton(
                    ico: Icons.logout,
                    title: l10n.profileLogOut,
                    isDestructive: true,
                    onCall: () {
                      context.read<AuthController>().signOut();
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => AuthGateWay()),
                        (route) => false,
                      );
                    },
                  ),
                );
                final heroCard = _ProfileHeroCard(
                  displayName: displayName,
                  displayPhone: displayPhone,
                  displayEmail: displayEmail,
                  avatarUrl: avatarUrl,
                  gender: gender,
                  roleLabel: roleLabel,
                  onEdit: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfileUpdatePage(),
                      ),
                    );
                  },
                );
                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    12,
                    horizontal,
                    MediaQuery.paddingOf(context).bottom + 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: wide ? AppLayout.contentMaxWidth : 640,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ProfileHeader(
                            title: l10n.profileTitle,
                            showBack: !isMainScreen,
                          ),
                          const SizedBox(height: 18),
                          if (wide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 5, child: heroCard),
                                const SizedBox(width: 24),
                                Expanded(
                                  flex: 4,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      menuCard,
                                      const SizedBox(height: 14),
                                      logoutCard,
                                    ],
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            heroCard,
                            const SizedBox(height: 20),
                            menuCard,
                            const SizedBox(height: 14),
                            logoutCard,
                          ],
                        ],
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
}

class _ProfileBackdrop extends StatelessWidget {
  const _ProfileBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.light, AppColors.greyAqua, AppColors.light],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -110,
            right: -80,
            child: _GlowBlob(
              size: 300,
              color: AppColors.aquaTeal,
              opacity: 0.42,
            ),
          ),
          Positioned(
            top: 240,
            left: -120,
            child: _GlowBlob(
              size: 280,
              color: AppColors.mintLight,
              opacity: 0.45,
            ),
          ),
          Positioned(
            bottom: -130,
            right: -70,
            child: _GlowBlob(
              size: 320,
              color: AppColors.aquaTeal,
              opacity: 0.32,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.45),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.title, required this.showBack});

  final String title;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (showBack)
            Align(
              alignment: Alignment.centerLeft,
              child: _GlassIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.maybePop(context),
              ),
            ),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.gray800,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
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
            onTap: onTap,
            child: Icon(icon, size: 18, color: AppColors.gray800),
          ),
        ),
      ),
    );
  }
}

class _GlassSurface extends StatelessWidget {
  const _GlassSurface({
    required this.child,
    this.borderRadius = 26,
    this.padding = const EdgeInsets.all(6),
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.light.withValues(alpha: 0.80),
                AppColors.light.withValues(alpha: 0.44),
              ],
            ),
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.78),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.14),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: AppColors.gray900.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.displayName,
    required this.displayPhone,
    required this.displayEmail,
    required this.onEdit,
    this.avatarUrl,
    this.gender,
    this.roleLabel,
  });

  final String displayName;
  final String displayPhone;
  final String displayEmail;
  final String? avatarUrl;
  final String? gender;
  final String? roleLabel;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 330;
        final avatarRadius = compact ? 34.0 : 46.0;
        return _GlassSurface(
          borderRadius: 30,
          padding: EdgeInsets.all(compact ? 16 : 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ProfileAvatar(
                radius: avatarRadius,
                tooltip: l10n.profileEditTooltip,
                avatarUrl: avatarUrl,
                gender: gender,
                onEdit: onEdit,
              ),
              SizedBox(width: compact ? 12 : 18),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.gray900,
                        fontSize: compact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    if (roleLabel != null) ...[
                      const SizedBox(height: 7),
                      _RolePill(label: roleLabel!),
                    ],
                    const SizedBox(height: 10),
                    _ContactLine(
                      icon: Icons.phone_outlined,
                      text: displayPhone,
                      compact: compact,
                    ),
                    const SizedBox(height: 5),
                    _ContactLine(
                      icon: Icons.mail_outline_rounded,
                      text: displayEmail,
                      compact: compact,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.radius,
    required this.tooltip,
    required this.onEdit,
    this.avatarUrl,
    this.gender,
  });

  final double radius;
  final String tooltip;
  final VoidCallback onEdit;
  final String? avatarUrl;
  final String? gender;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.brand,
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.36),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: UserAvatar(
            radius: radius,
            avatarUrl: avatarUrl,
            gender: gender,
          ),
        ),
        Positioned(
          right: -4,
          bottom: -4,
          child: Tooltip(
            message: tooltip,
            child: Material(
              color: Colors.transparent,
              child: Ink(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppGradients.brand,
                  border: Border.all(
                    color: AppColors.light.withValues(alpha: 0.85),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.aquaTeal.withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onEdit,
                  child: const Icon(
                    Icons.edit_outlined,
                    size: 18,
                    color: AppColors.light,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.aquaTeal.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.aquaTeal.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.gray800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({
    required this.icon,
    required this.text,
    required this.compact,
  });

  final IconData icon;
  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: compact ? 14 : 15, color: AppColors.aquaTeal),
        SizedBox(width: compact ? 5 : 7),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.w500,
              color: AppColors.gray600,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassDivider extends StatelessWidget {
  const _GlassDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.only(left: 68, right: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.gray300.withValues(alpha: 0),
            AppColors.gray300.withValues(alpha: 0.5),
            AppColors.gray300.withValues(alpha: 0),
          ],
        ),
      ),
    );
  }
}

class SettingButton extends StatelessWidget {
  final IconData ico;
  final String title;
  final VoidCallback onCall;
  final bool isDestructive;

  const SettingButton({
    super.key,
    required this.ico,
    required this.title,
    required this.onCall,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(18);
    final iconDecoration = isDestructive
        ? BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.red.withValues(alpha: 0.14),
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.8),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.red.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          )
        : BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.brand,
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.75),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          );

    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onCall,
          borderRadius: radius,
          splashColor: AppColors.aquaTeal.withValues(alpha: 0.12),
          highlightColor: AppColors.aquaTeal.withValues(alpha: 0.06),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: iconDecoration,
                  child: Icon(
                    ico,
                    size: 20,
                    color: isDestructive ? AppColors.red : AppColors.light,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: isDestructive ? AppColors.red : AppColors.gray800,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: isDestructive
                      ? AppColors.red.withValues(alpha: 0.65)
                      : AppColors.gray400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
