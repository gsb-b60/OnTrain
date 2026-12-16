import 'package:flutter/material.dart';
import 'package:ontrain/L10n/app_localizations.dart';

/// One specialty card on the browse screen.
///
/// [title] is the canonical English value matched against trainer bios and
/// headlines by `PTController.filterBySpecialty`; the localized callbacks
/// provide the display strings for the active locale.
class Specialty {
  const Specialty({
    required this.title,
    required this.description,
    required this.icon,
    required this.localizedTitle,
    required this.localizedDescription,
  });

  final String title;
  final String description;
  final IconData icon;
  final String Function(AppLocalizations l10n) localizedTitle;
  final String Function(AppLocalizations l10n) localizedDescription;
}

final List<Specialty> specialtyCatalog = [
  Specialty(
    title: 'Weight Loss',
    description:
        'Programs focused on fat burning and healthy weight reduction.',
    icon: Icons.fitness_center,
    localizedTitle: (l10n) => l10n.specialtyWeightLossTitle,
    localizedDescription: (l10n) => l10n.specialtyWeightLossDesc,
  ),
  Specialty(
    title: 'Bodybuilding',
    description: 'Muscle hypertrophy and strength training for peak physique.',
    icon: Icons.accessibility_new,
    localizedTitle: (l10n) => l10n.specialtyBodybuildingTitle,
    localizedDescription: (l10n) => l10n.specialtyBodybuildingDesc,
  ),
  Specialty(
    title: 'Yoga & Flexibility',
    description: 'Enhance your range of motion and find inner peace.',
    icon: Icons.self_improvement,
    localizedTitle: (l10n) => l10n.specialtyYogaTitle,
    localizedDescription: (l10n) => l10n.specialtyYogaDesc,
  ),
  Specialty(
    title: 'Cardio & HIIT',
    description: 'High-intensity interval training to boost heart health.',
    icon: Icons.speed,
    localizedTitle: (l10n) => l10n.specialtyCardioTitle,
    localizedDescription: (l10n) => l10n.specialtyCardioDesc,
  ),
  Specialty(
    title: 'Nutrition Coaching',
    description: 'Personalized meal plans and dietary guidance.',
    icon: Icons.restaurant,
    localizedTitle: (l10n) => l10n.specialtyNutritionTitle,
    localizedDescription: (l10n) => l10n.specialtyNutritionDesc,
  ),
  Specialty(
    title: 'Rehabilitation',
    description: 'Recover from injuries with specialized corrective exercises.',
    icon: Icons.healing,
    localizedTitle: (l10n) => l10n.specialtyRehabTitle,
    localizedDescription: (l10n) => l10n.specialtyRehabDesc,
  ),
];

/// Localized display title for a canonical specialty value stored in
/// `PTController.currentSpecialty`, falling back to the raw value.
String localizedSpecialtyTitle(AppLocalizations l10n, String canonicalTitle) {
  for (final specialty in specialtyCatalog) {
    if (specialty.title == canonicalTitle) {
      return specialty.localizedTitle(l10n);
    }
  }
  return canonicalTitle;
}
