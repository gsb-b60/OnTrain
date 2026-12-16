import 'package:ontrain/L10n/app_localizations.dart';
import 'package:ontrain/data/object/pt_filter.dart';

/// Localized label for an experience bucket on the filter page.
extension PTExperienceRangeL10n on PTExperienceRange {
  String localizedLabel(AppLocalizations l10n) {
    switch (this) {
      case PTExperienceRange.junior:
        return l10n.experienceJunior;
      case PTExperienceRange.mid:
        return l10n.experienceMid;
      case PTExperienceRange.senior:
        return l10n.experienceSenior;
    }
  }
}

/// Localized version of [PTFilter.summary] used by the active-filter chip.
///
/// [PTFilter.summary] stays English for non-widget callers and tests; this
/// extension formats the same information using the active locale.
extension PTFilterL10n on PTFilter {
  String localizedSummary(AppLocalizations l10n) {
    final parts = <String>[];

    if (genders.isNotEmpty) {
      final labels = genders.map((value) => _genderLabel(l10n, value)).toList()
        ..sort();
      parts.add(labels.join(' / '));
    }

    if (experienceRanges.isNotEmpty) {
      final ranges = experienceRanges.toList()
        ..sort((a, b) => a.minYears.compareTo(b.minYears));
      parts.add(ranges.map((range) => range.localizedLabel(l10n)).join(', '));
    }

    if (minAge != null && maxAge != null) {
      parts.add(l10n.filterSummaryYearsRange('$minAge', '$maxAge'));
    } else if (minAge != null) {
      parts.add(l10n.filterSummaryYearsMin('$minAge'));
    } else if (maxAge != null) {
      parts.add(l10n.filterSummaryYearsMax('$maxAge'));
    }

    if (topRatedOnly) {
      parts.add(l10n.filterSummaryTopRated);
    }

    return parts.join(' · ');
  }

  static String _genderLabel(AppLocalizations l10n, String value) {
    switch (value) {
      case PTFilter.genderMale:
        return l10n.genderMale;
      case PTFilter.genderFemale:
        return l10n.genderFemale;
      case 'other':
        return l10n.genderOther;
      case 'prefer_not_to_say':
        return l10n.genderPreferNotToSay;
      default:
        return value;
    }
  }
}
