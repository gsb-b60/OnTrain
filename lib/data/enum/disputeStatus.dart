enum DisputeStatus {
  open('open', 'Open'),
  resolvedClient('resolved_client', 'Resolved (Client)'),
  resolvedPt('resolved_pt', 'Resolved (PT)'),
  resolvedSplit('resolved_split', 'Resolved (Split)'),
  refunded('refunded', 'Refunded');

  final String dbValue;

  /// Human-readable UI label. The single source of truth for every status
  /// chip; do not duplicate these strings in widgets.
  final String displayName;

  const DisputeStatus(this.dbValue, this.displayName);

  static DisputeStatus fromString(String value) {
    return DisputeStatus.values.firstWhere(
      (e) => e.dbValue == value.toLowerCase(),
      orElse: () => DisputeStatus.open,
    );
  }
}
