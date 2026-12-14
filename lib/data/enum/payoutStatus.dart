enum PayoutStatus {
  pending('pending', 'Pending'),
  processing('processing', 'Processing'),
  completed('completed', 'Completed'),
  failed('failed', 'Failed'),
  cancelled('cancelled', 'Cancelled');

  final String dbValue;

  /// Human-readable UI label. The single source of truth for every status
  /// chip; do not duplicate these strings in widgets.
  final String displayName;

  const PayoutStatus(this.dbValue, this.displayName);

  static PayoutStatus fromString(String value) {
    return PayoutStatus.values.firstWhere(
      (e) => e.dbValue == value.toLowerCase(),
      orElse: () => PayoutStatus.pending,
    );
  }
}
