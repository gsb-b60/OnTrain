import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/L10n/enum_labels.dart';
import 'package:ontrain/L10n/l10n.dart';
import 'package:ontrain/data/enum/bookingStatus.dart';
import 'package:ontrain/feature/specialties/specialty_catalog.dart';

void main() {
  test('the generated catalogs expose English and Vietnamese labels', () async {
    final english = await AppLocalizations.delegate.load(const Locale('en'));
    final vietnamese = await AppLocalizations.delegate.load(const Locale('vi'));

    expect(english.signInTitle, 'Sign In');
    expect(vietnamese.signInTitle, 'Đăng nhập');
    expect(BookingStatus.completed.label(english), 'Completed');
    expect(BookingStatus.completed.label(vietnamese), 'Hoàn thành');
    expect(specialtyCatalog.first.localizedTitle(english), 'Weight Loss');
    expect(specialtyCatalog.first.localizedTitle(vietnamese), 'Giảm cân');
  });

  testWidgets('MaterialApp selects the requested locale', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) => Text(context.l10n.signUpButton)),
      ),
    );

    expect(find.text('Đăng ký'), findsOneWidget);
  });

  testWidgets('context localization safely falls back to English', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(builder: (context) => Text(context.l10n.commonBack)),
      ),
    );

    expect(find.text('Back'), findsOneWidget);
  });
}
