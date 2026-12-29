import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';

/// Circular user picture that falls back to a gender-based default avatar.
///
/// [avatarUrl] is the public URL stored in `profiles.avatar_url` (Supabase
/// Storage or an OAuth provider picture). When it is missing, blank or fails
/// to load, [DefaultAvatar] is shown instead.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.avatarUrl, this.gender, this.radius = 24});

  /// `profiles.gender` values that get a dedicated silhouette.
  static const String genderMale = 'male';
  static const String genderFemale = 'female';

  final String? avatarUrl;

  /// `profiles.gender`: `male`, `female`, `other` or `prefer_not_to_say`.
  final String? gender;

  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = avatarUrl?.trim();
    final size = radius * 2;
    if (url == null || url.isEmpty) {
      return DefaultAvatar(gender: gender, radius: radius);
    }

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) =>
              DefaultAvatar(gender: gender, radius: radius),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return DefaultAvatar(gender: gender, radius: radius);
          },
        ),
      ),
    );
  }
}

/// Gender-aware placeholder shown when a user has no profile picture.
class DefaultAvatar extends StatelessWidget {
  const DefaultAvatar({super.key, this.gender, this.radius = 24});

  final String? gender;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final isMale = gender == UserAvatar.genderMale;
    final isFemale = gender == UserAvatar.genderFemale;

    final Color background;
    final Color foreground;
    final IconData icon;
    if (isMale) {
      background = AppColors.avatarMaleBackground;
      foreground = AppColors.avatarMaleForeground;
      icon = Icons.man_rounded;
    } else if (isFemale) {
      background = AppColors.avatarFemaleBackground;
      foreground = AppColors.avatarFemaleForeground;
      icon = Icons.woman_rounded;
    } else {
      background = AppColors.greyAqua;
      foreground = AppColors.aquaTeal;
      icon = Icons.person_rounded;
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: background,
      child: Icon(icon, color: foreground, size: radius * 1.2),
    );
  }
}
