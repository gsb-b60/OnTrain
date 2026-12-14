enum EarningsStatus {
  pending('pending', 'Pending'),
  released('released', 'Released'),
  paidOut('paid_out', 'Paid Out');

  final String dbValue;

  /// Human-readable UI label. The single source of truth for every status
  /// chip; do not duplicate these strings in widgets.
  final String displayName;

  const EarningsStatus(this.dbValue, this.displayName);

  static EarningsStatus fromString(String value) {
    return EarningsStatus.values.firstWhere(
      (e) => e.dbValue == value.toLowerCase(),
      orElse: () => EarningsStatus.pending,
    );
  }
}
