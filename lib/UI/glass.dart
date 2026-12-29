import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

/// Soft gradient canvas with blurred brand glows used behind glass surfaces.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.light, AppColors.greyAqua, AppColors.light],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: const [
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

/// Frosted translucent panel with a light rim and soft brand shadow.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 26,
    this.padding = const EdgeInsets.all(6),
    this.blurSigma = 20,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double blurSigma;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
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

/// Circular frosted action button used across glass screens.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.iconColor = AppColors.gray800,
    this.size = 42,
    this.emphasized = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color iconColor;
  final double size;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final decoration = emphasized
        ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.brand,
            border: Border.all(
              color: AppColors.light.withValues(alpha: 0.85),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.aquaTeal.withValues(alpha: 0.36),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          )
        : BoxDecoration(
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
          );

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          width: size,
          height: size,
          decoration: decoration,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(
              icon,
              size: size * 0.46,
              color: emphasized ? AppColors.light : iconColor,
            ),
          ),
        ),
      ),
    );
  }
}
