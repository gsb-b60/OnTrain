import 'package:flutter/material.dart';
import 'package:ontrain/L10n/filter_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';
import 'package:ontrain/core/responsive.dart';
import 'package:ontrain/data/object/pt_filter.dart';

/// Full-screen picker for the PT discovery filters.
///
/// The page returns a [PTFilter] through [Navigator.pop]; the caller
/// (`PTListpage`) applies it to [PTController]. Controls are built from
/// [PTExperienceRange] so the buckets used by the UI and the predicate can
/// never drift apart.
class Filterpage extends StatefulWidget {
  const Filterpage({super.key, this.initialFilter = const PTFilter()});

  /// Filter currently applied, used to preselect controls when reopened.
  final PTFilter initialFilter;

  @override
  State<Filterpage> createState() => _FilterpageState();
}

class _FilterpageState extends State<Filterpage> {
  static const double _minAge = 18;
  static const double _maxAge = 65;

  late Set<String> _genders;
  late Set<PTExperienceRange> _experienceRanges;
  late bool _topRatedOnly;
  late bool _ageEnabled;
  late RangeValues _ageRange;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilter;
    _genders = {...initial.genders};
    _experienceRanges = {...initial.experienceRanges};
    _topRatedOnly = initial.topRatedOnly;
    _ageEnabled = initial.minAge != null || initial.maxAge != null;
    _ageRange = RangeValues(
      _clampAge(initial.minAge ?? _minAge.round()),
      _clampAge(initial.maxAge ?? _maxAge.round()),
    );
  }

  double _clampAge(int age) =>
      age.toDouble().clamp(_minAge, _maxAge).toDouble();

  PTFilter get _filter => PTFilter(
    genders: Set.unmodifiable(_genders),
    experienceRanges: Set.unmodifiable(_experienceRanges),
    minAge: _ageEnabled ? _ageRange.start.round() : null,
    maxAge: _ageEnabled ? _ageRange.end.round() : null,
    topRatedOnly: _topRatedOnly,
  );

  void _reset() {
    setState(() {
      _genders.clear();
      _experienceRanges.clear();
      _topRatedOnly = false;
      _ageEnabled = false;
      _ageRange = const RangeValues(_minAge, _maxAge);
    });
  }

  void _applyAndPop() {
    Navigator.pop(context, _filter);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(color: AppColors.aquaTeal),
            height: 65,
            width: double.infinity,
            child: Stack(
              children: [
                Center(
                  child: Text(
                    l10n.filtersTitle,
                    style: TextStyle(
                      color: AppColors.light,
                      fontWeight: FontWeight.bold,
                      fontSize: AppSizes.medium,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back_ios, color: AppColors.light),
                    tooltip: l10n.commonBack,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ResponsiveContent(
              maxWidth: 720,
              fillHeight: true,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _reset,
                        icon: const Icon(Icons.restart_alt, size: 18),
                        label: Text(l10n.filtersReset),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.aquaTeal,
                        ),
                      ),
                    ),
                    _sectionTitle(l10n.filtersGender),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _choiceChip(
                          label: l10n.genderMale,
                          selected: _genders.contains(PTFilter.genderMale),
                          onSelected: (selected) => setState(() {
                            selected
                                ? _genders.add(PTFilter.genderMale)
                                : _genders.remove(PTFilter.genderMale);
                          }),
                        ),
                        _choiceChip(
                          label: l10n.genderFemale,
                          selected: _genders.contains(PTFilter.genderFemale),
                          onSelected: (selected) => setState(() {
                            selected
                                ? _genders.add(PTFilter.genderFemale)
                                : _genders.remove(PTFilter.genderFemale);
                          }),
                        ),
                      ],
                    ),
                    const Divider(height: 32),
                    Row(
                      children: [
                        const Icon(Icons.star, color: AppColors.warning),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.filtersTopRated,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Switch(
                          value: _topRatedOnly,
                          onChanged: (value) =>
                              setState(() => _topRatedOnly = value),
                          activeThumbColor: AppColors.aquaTeal,
                        ),
                      ],
                    ),
                    const Divider(height: 32),
                    _sectionTitle(l10n.filtersExperience),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: PTExperienceRange.values
                          .map(
                            (range) => _choiceChip(
                              label: range.localizedLabel(l10n),
                              selected: _experienceRanges.contains(range),
                              onSelected: (selected) => setState(() {
                                selected
                                    ? _experienceRanges.add(range)
                                    : _experienceRanges.remove(range);
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    const Divider(height: 32),
                    Row(
                      children: [
                        _sectionTitle(l10n.filtersAge),
                        const Spacer(),
                        Switch(
                          value: _ageEnabled,
                          onChanged: (value) =>
                              setState(() => _ageEnabled = value),
                          activeThumbColor: AppColors.aquaTeal,
                        ),
                      ],
                    ),
                    if (_ageEnabled) ...[
                      RangeSlider(
                        values: _ageRange,
                        min: _minAge,
                        max: _maxAge,
                        divisions: (_maxAge - _minAge).round(),
                        labels: RangeLabels(
                          _ageRange.start.round().toString(),
                          _ageRange.end.round().toString(),
                        ),
                        onChanged: (values) =>
                            setState(() => _ageRange = values),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(l10n.yearsCount('${_ageRange.start.round()}')),
                            Text(l10n.yearsCount('${_ageRange.end.round()}')),
                          ],
                        ),
                      ),
                    ] else
                      Text(
                        l10n.filtersAgeHint,
                        style: const TextStyle(color: AppColors.gray500),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(30, 12, 30, 16),
            decoration: const BoxDecoration(
              color: AppColors.light,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _applyAndPop,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.aquaTeal,
                  foregroundColor: AppColors.light,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  l10n.filtersApply,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.medium,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.aquaTeal,
        fontSize: AppSizes.small,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _choiceChip({
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      backgroundColor: AppColors.light,
      selectedColor: AppColors.aquaTeal,
      side: const BorderSide(color: AppColors.aquaTeal),
      labelStyle: TextStyle(
        color: selected ? AppColors.light : AppColors.gray700,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
