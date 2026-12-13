enum BookingStatus {
  pending('pending', 'Pending'),
  confirmed('confirmed', 'Confirmed'),
  inProgress('in_progress', 'In Progress'),
  completed('completed', 'Completed'),
  cancelledByClient('cancelled_by_client', 'Cancelled by Client'),
  cancelledByPt('cancelled_by_pt', 'Cancelled by PT'),
  noShowClient('no_show_client', 'No Show (Client)'),
  noShowPt('no_show_pt', 'No Show (PT)'),
  refunded('refunded', 'Refunded'),
  disputed('disputed', 'Disputed'),
  expired('expired', 'Expired');

  final String dbValue;

  /// Human-readable UI label. The single source of truth for every status
  /// chip; do not duplicate these strings in widgets.
  final String displayName;

  const BookingStatus(this.dbValue, this.displayName);

  static BookingStatus fromString(String value) {
    return BookingStatus.values.firstWhere(
      (e) => e.dbValue == value.toLowerCase(),
      orElse: () => BookingStatus.pending,
    );
  }
}
