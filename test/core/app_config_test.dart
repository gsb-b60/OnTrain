import 'package:flutter_test/flutter_test.dart';
import 'package:ontrain/core/config/app_config.dart';

void main() {
  group('AppConfig', () {
    test('requires both values', () {
      const config = AppConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: '',
      );

      expect(config.isConfigured, isFalse);
      expect(config.missingKeys, [AppConfig.supabaseAnonKeyKey]);
    });

    test('treats whitespace-only values as missing', () {
      const config = AppConfig(supabaseUrl: '   ', supabaseAnonKey: '\n');

      expect(config.isConfigured, isFalse);
      expect(config.missingKeys, [
        AppConfig.supabaseUrlKey,
        AppConfig.supabaseAnonKeyKey,
      ]);
    });

    test('is configured when both values are present', () {
      const config = AppConfig(
        supabaseUrl: 'https://example.supabase.co',
        supabaseAnonKey: 'publishable-key',
      );

      expect(config.isConfigured, isTrue);
      expect(config.missingKeys, isEmpty);
    });
  });
}
