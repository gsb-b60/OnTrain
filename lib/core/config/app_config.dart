/// Build-time configuration supplied with `--dart-define` or
/// `--dart-define-from-file`.
///
/// No backend credentials live in source. A build without `SUPABASE_URL` and
/// `SUPABASE_ANON_KEY` boots into the setup screen instead of starting against
/// empty endpoints.
class AppConfig {
  const AppConfig({required this.supabaseUrl, required this.supabaseAnonKey});

  /// Names of the `--dart-define` keys this build reads.
  static const String supabaseUrlKey = 'SUPABASE_URL';
  static const String supabaseAnonKeyKey = 'SUPABASE_ANON_KEY';

  /// The configuration compiled into this build.
  static const AppConfig fromEnvironment = AppConfig(
    supabaseUrl: String.fromEnvironment(supabaseUrlKey),
    supabaseAnonKey: String.fromEnvironment(supabaseAnonKeyKey),
  );

  final String supabaseUrl;
  final String supabaseAnonKey;

  /// `true` when both credentials are present and non-blank.
  bool get isConfigured => missingKeys.isEmpty;

  /// The define keys missing from this build, in declaration order.
  List<String> get missingKeys => [
    if (supabaseUrl.trim().isEmpty) supabaseUrlKey,
    if (supabaseAnonKey.trim().isEmpty) supabaseAnonKeyKey,
  ];
}
