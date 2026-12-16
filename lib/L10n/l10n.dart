import 'package:flutter/widgets.dart';
import 'package:ontrain/L10n/app_localizations.dart';

export 'package:ontrain/L10n/app_localizations.dart';

/// Convenience access to the generated localizations.
///
/// Falls back to English when the widget tree does not install the
/// [AppLocalizations] delegate (for example, narrow widget tests that pump a
/// bare [MaterialApp]). The real app always installs the delegates in
/// `main.dart`, so device locale switching is handled by Flutter.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? lookupAppLocalizations(const Locale('en'));
}
