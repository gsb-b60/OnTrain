import 'package:ontrain/L10n/app_localizations.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/data/enum/cancelReason.dart';
import 'package:ontrain/data/enum/disputeStatus.dart';
import 'package:ontrain/data/enum/earningsStatus.dart';
import 'package:ontrain/data/enum/payoutStatus.dart';
import 'package:ontrain/data/enum/ptStatus.dart';
import 'package:ontrain/data/enum/sessionState.dart';
import 'package:ontrain/data/enum/userRole.dart';

/// Localized labels for the domain enums.
///
/// The enums keep `displayName` as the English database-facing fallback for
/// non-widget callers and tests; UI code reads the active locale through these
/// extensions instead.
extension BookingStatusL10n on BookingStatus {
  String label(AppLocalizations l10n) {
    switch (this) {
      case BookingStatus.pending:
        return l10n.bookingStatusPending;
      case BookingStatus.confirmed:
        return l10n.bookingStatusConfirmed;
      case BookingStatus.inProgress:
        return l10n.bookingStatusInProgress;
      case BookingStatus.completed:
        return l10n.bookingStatusCompleted;
      case BookingStatus.cancelledByClient:
        return l10n.bookingStatusCancelledByClient;
      case BookingStatus.cancelledByPt:
        return l10n.bookingStatusCancelledByPt;
      case BookingStatus.noShowClient:
        return l10n.bookingStatusNoShowClient;
      case BookingStatus.noShowPt:
        return l10n.bookingStatusNoShowPt;
      case BookingStatus.refunded:
        return l10n.bookingStatusRefunded;
      case BookingStatus.disputed:
        return l10n.bookingStatusDisputed;
      case BookingStatus.expired:
        return l10n.bookingStatusExpired;
    }
  }
}

extension CancelReasonL10n on CancelReason {
  String label(AppLocalizations l10n) {
    switch (this) {
      case CancelReason.rescheduling:
        return l10n.cancelReasonRescheduling;
      case CancelReason.unexpectedWork:
        return l10n.cancelReasonUnexpectedWork;
      case CancelReason.weather:
        return l10n.cancelReasonWeather;
      case CancelReason.others:
        return l10n.cancelReasonOthers;
    }
  }
}

extension DisputeStatusL10n on DisputeStatus {
  String label(AppLocalizations l10n) {
    switch (this) {
      case DisputeStatus.open:
        return l10n.disputeStatusOpen;
      case DisputeStatus.resolvedClient:
        return l10n.disputeStatusResolvedClient;
      case DisputeStatus.resolvedPt:
        return l10n.disputeStatusResolvedPt;
      case DisputeStatus.resolvedSplit:
        return l10n.disputeStatusResolvedSplit;
      case DisputeStatus.refunded:
        return l10n.disputeStatusRefunded;
    }
  }
}

extension EarningsStatusL10n on EarningsStatus {
  String label(AppLocalizations l10n) {
    switch (this) {
      case EarningsStatus.pending:
        return l10n.earningsStatusPending;
      case EarningsStatus.released:
        return l10n.earningsStatusReleased;
      case EarningsStatus.paidOut:
        return l10n.earningsStatusPaidOut;
    }
  }
}

extension PayoutStatusL10n on PayoutStatus {
  String label(AppLocalizations l10n) {
    switch (this) {
      case PayoutStatus.pending:
        return l10n.payoutStatusPending;
      case PayoutStatus.processing:
        return l10n.payoutStatusProcessing;
      case PayoutStatus.completed:
        return l10n.payoutStatusCompleted;
      case PayoutStatus.failed:
        return l10n.payoutStatusFailed;
      case PayoutStatus.cancelled:
        return l10n.payoutStatusCancelled;
    }
  }
}

extension UserRoleL10n on UserRole {
  String label(AppLocalizations l10n) {
    switch (this) {
      case UserRole.client:
        return l10n.roleClient;
      case UserRole.pt:
        return l10n.rolePt;
      case UserRole.admin:
        return l10n.roleAdmin;
    }
  }
}

extension PTStatusL10n on PTStatus {
  String label(AppLocalizations l10n) {
    switch (this) {
      case PTStatus.draft:
        return l10n.ptStatusDraft;
      case PTStatus.pendingReview:
        return l10n.ptStatusPendingReview;
      case PTStatus.active:
        return l10n.ptStatusActive;
      case PTStatus.suspended:
        return l10n.ptStatusSuspended;
      case PTStatus.rejected:
        return l10n.ptStatusRejected;
    }
  }
}

extension SessionStateL10n on SessionState {
  String label(AppLocalizations l10n) {
    switch (this) {
      case SessionState.booked:
        return l10n.sessionStateBooked;
      case SessionState.completed:
        return l10n.sessionStateCompleted;
      case SessionState.canceled:
        return l10n.sessionStateCanceled;
    }
  }
}
