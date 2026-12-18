import 'package:flutter/material.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/data/enum/earningsStatus.dart';
import 'package:ontrain/data/enum/payoutStatus.dart';

/// Rounded badge that labels a status.
///
/// Sessions, disputes, earnings and payouts all render their status through
/// this widget so the look and spacing stay identical, and the text always
/// comes from the localized status enum label (`enum.label(l10n)`).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  /// Text shown inside the badge. Pass the enum's localized label.
  final String label;

  /// Border, icon and text colour.
  final Color color;

  /// Leading glyph. Defaults to a small filled dot.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSizes.radius),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? Icons.circle, size: 8, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: AppSizes.small - 2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Status glyph on a tinted circle, used as a list tile's leading avatar.
class StatusIcon extends StatelessWidget {
  const StatusIcon({super.key, required this.color, required this.icon});

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.12),
      child: Icon(icon, color: color, size: 20),
    );
  }
}

/// Colour of a booking status badge.
extension BookingStatusStyle on BookingStatus {
  Color get color {
    switch (this) {
      case BookingStatus.pending:
        return AppColors.warning;
      case BookingStatus.confirmed:
      case BookingStatus.inProgress:
      case BookingStatus.completed:
        return AppColors.aquaTeal;
      case BookingStatus.cancelledByClient:
      case BookingStatus.cancelledByPt:
        return AppColors.gray500;
      case BookingStatus.noShowClient:
      case BookingStatus.noShowPt:
        return AppColors.red;
      case BookingStatus.disputed:
        return AppColors.warning;
      case BookingStatus.refunded:
        return AppColors.success;
      case BookingStatus.expired:
        return AppColors.gray500;
    }
  }
}

/// Colour and glyph of a dispute status.
extension DisputeStatusStyle on DisputeStatus {
  Color get color {
    switch (this) {
      case DisputeStatus.open:
        return AppColors.warning;
      case DisputeStatus.resolvedClient:
        return AppColors.success;
      case DisputeStatus.resolvedPt:
        return Colors.blue;
      case DisputeStatus.resolvedSplit:
        return Colors.purple;
      case DisputeStatus.refunded:
        return AppColors.warning;
    }
  }

  IconData get icon {
    switch (this) {
      case DisputeStatus.open:
        return Icons.hourglass_empty;
      case DisputeStatus.resolvedClient:
      case DisputeStatus.resolvedPt:
      case DisputeStatus.resolvedSplit:
        return Icons.check_circle;
      case DisputeStatus.refunded:
        return Icons.money_off;
    }
  }
}

/// Colour and glyph of an earning status.
extension EarningsStatusStyle on EarningsStatus {
  Color get color {
    switch (this) {
      case EarningsStatus.pending:
        return AppColors.warning;
      case EarningsStatus.released:
        return AppColors.aquaTeal;
      case EarningsStatus.paidOut:
        return AppColors.success;
    }
  }

  IconData get icon {
    switch (this) {
      case EarningsStatus.pending:
        return Icons.hourglass_empty;
      case EarningsStatus.released:
        return Icons.check_circle;
      case EarningsStatus.paidOut:
        return Icons.account_balance_wallet;
    }
  }
}

/// Colour and glyph of a payout status.
extension PayoutStatusStyle on PayoutStatus {
  Color get color {
    switch (this) {
      case PayoutStatus.pending:
        return AppColors.warning;
      case PayoutStatus.processing:
        return Colors.blue;
      case PayoutStatus.completed:
        return AppColors.success;
      case PayoutStatus.failed:
        return AppColors.red;
      case PayoutStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData get icon {
    switch (this) {
      case PayoutStatus.pending:
        return Icons.hourglass_empty;
      case PayoutStatus.processing:
        return Icons.sync;
      case PayoutStatus.completed:
        return Icons.check_circle;
      case PayoutStatus.failed:
        return Icons.error;
      case PayoutStatus.cancelled:
        return Icons.cancel;
    }
  }
}
