import 'package:ontrain/data/object/pt.dart';

/// Experience buckets offered on the filter page.
///
/// The buckets are multi-select (OR) because they partition the experience
/// space, and each one maps to a range on `pt_profiles.years_experience`.
enum PTExperienceRange {
  junior('1-5 years', 1, 5),
  mid('6-9 years', 6, 9),
  senior('10+ years', 10, null);

  const PTExperienceRange(this.label, this.minYears, this.maxYears);

  final String label;
  final int minYears;
  final int? maxYears;

  bool includes(int years) {
    final max = maxYears;
    return years >= minYears && (max == null || years <= max);
  }
}

/// Immutable set of discovery filters for the PT list.
///
/// Every category is optional and the categories are combined with AND:
/// a trainer must satisfy the selected genders, one of the selected experience
/// buckets, the age window and the rating threshold (when enabled).
///
/// Trainers with an unknown value are excluded when a filter on that field is
/// active - showing them would silently ignore the user's choice. That matters
/// for `gender` / `date_of_birth`, which live on `profiles` and are nullable.
class PTFilter {
  const PTFilter({
    this.genders = const <String>{},
    this.experienceRanges = const <PTExperienceRange>{},
    this.minAge,
    this.maxAge,
    this.topRatedOnly = false,
  }) : assert(minAge == null || minAge >= 0),
       assert(maxAge == null || minAge == null || minAge <= maxAge);

  /// `profiles.gender` values offered by the UI.
  static const String genderMale = 'male';
  static const String genderFemale = 'female';

  /// "Top rated" starts at 4.5 stars, matching the filled stars in the UI.
  static const double topRatedThreshold = 4.5;

  final Set<String> genders;
  final Set<PTExperienceRange> experienceRanges;
  final int? minAge;
  final int? maxAge;
  final bool topRatedOnly;

  bool get isActive =>
      genders.isNotEmpty ||
      experienceRanges.isNotEmpty ||
      minAge != null ||
      maxAge != null ||
      topRatedOnly;

  bool matches(PT pt, {DateTime? now}) {
    if (genders.isNotEmpty) {
      final gender = pt.gender;
      if (gender == null || !genders.contains(gender)) return false;
    }

    if (experienceRanges.isNotEmpty &&
        !experienceRanges.any((range) => range.includes(pt.yearsExperience))) {
      return false;
    }

    if (minAge != null || maxAge != null) {
      final age = pt.ageAt(now ?? DateTime.now());
      if (age == null) return false;
      if (minAge != null && age < minAge!) return false;
      if (maxAge != null && age > maxAge!) return false;
    }

    if (topRatedOnly && (pt.ratingAvg ?? 0) < topRatedThreshold) {
      return false;
    }

    return true;
  }

  /// Short human-readable description used for the active-filter chip.
  String get summary {
    final parts = <String>[];

    if (genders.isNotEmpty) {
      final labels = genders.map(_genderLabel).toList()..sort();
      parts.add(labels.join(' / '));
    }

    if (experienceRanges.isNotEmpty) {
      final ranges = experienceRanges.toList()
        ..sort((a, b) => a.minYears.compareTo(b.minYears));
      parts.add(ranges.map((range) => range.label).join(', '));
    }

    if (minAge != null && maxAge != null) {
      parts.add('$minAge-$maxAge yrs');
    } else if (minAge != null) {
      parts.add('$minAge+ yrs');
    } else if (maxAge != null) {
      parts.add('Up to $maxAge yrs');
    }

    if (topRatedOnly) {
      parts.add('Top rated');
    }

    return parts.join(' · ');
  }

  PTFilter copyWith({
    Set<String>? genders,
    Set<PTExperienceRange>? experienceRanges,
    int? minAge,
    int? maxAge,
    bool? topRatedOnly,
    bool clearAge = false,
  }) {
    return PTFilter(
      genders: genders ?? this.genders,
      experienceRanges: experienceRanges ?? this.experienceRanges,
      minAge: clearAge ? null : (minAge ?? this.minAge),
      maxAge: clearAge ? null : (maxAge ?? this.maxAge),
      topRatedOnly: topRatedOnly ?? this.topRatedOnly,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PTFilter &&
        _setEquals(other.genders, genders) &&
        _setEquals(other.experienceRanges, experienceRanges) &&
        other.minAge == minAge &&
        other.maxAge == maxAge &&
        other.topRatedOnly == topRatedOnly;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(genders),
    Object.hashAllUnordered(experienceRanges),
    minAge,
    maxAge,
    topRatedOnly,
  );

  @override
  String toString() =>
      'PTFilter(genders: $genders, experienceRanges: $experienceRanges, '
      'minAge: $minAge, maxAge: $maxAge, topRatedOnly: $topRatedOnly)';

  static String _genderLabel(String value) {
    switch (value) {
      case genderMale:
        return 'Male';
      case genderFemale:
        return 'Female';
      case 'other':
        return 'Other';
      case 'prefer_not_to_say':
        return 'Prefer not to say';
      default:
        return value;
    }
  }
}

bool _setEquals<T>(Set<T> a, Set<T> b) =>
    a.length == b.length && a.containsAll(b);
