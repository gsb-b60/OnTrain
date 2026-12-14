import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/core/config/app_config.dart';
import 'package:ontrain/feature/config/configErrorScreen.dart';
import 'package:ontrain/main.dart' as app;

Widget _app(AppConfig config) {
  return MaterialApp(home: ConfigErrorScreen(config: config));
}

void main() {
  testWidgets(
    'the real entry point shows the setup screen when config is missing',
    (tester) async {
      await app.main();
      await tester.pump();

      expect(find.byType(ConfigErrorScreen), findsOneWidget);
      expect(find.text('Supabase is not configured'), findsOneWidget);
    },
    // A developer running the suite with --dart-define-from-file=.env boots
    // the real app instead, so this case only applies to unconfigured builds.
    skip: AppConfig.fromEnvironment.isConfigured,
  );

  testWidgets('lists every missing define and the setup commands', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const AppConfig(supabaseUrl: '', supabaseAnonKey: '')),
    );

    expect(find.text('Supabase is not configured'), findsOneWidget);
    expect(find.text(AppConfig.supabaseUrlKey), findsOneWidget);
    expect(find.text(AppConfig.supabaseAnonKeyKey), findsOneWidget);
    expect(find.text('cp .env.example .env'), findsOneWidget);
    expect(
      find.text('flutter run --dart-define-from-file=.env'),
      findsOneWidget,
    );
  });

  testWidgets('only lists the define that is actually missing', (tester) async {
    await tester.pumpWidget(
      _app(
        const AppConfig(
          supabaseUrl: 'https://example.supabase.co',
          supabaseAnonKey: '',
        ),
      ),
    );

    expect(find.text(AppConfig.supabaseUrlKey), findsNothing);
    expect(find.text(AppConfig.supabaseAnonKeyKey), findsOneWidget);
  });
}
