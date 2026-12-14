import 'package:flutter/material.dart';
import 'package:ontrain/core/config/app_config.dart';
import 'package:ontrain/core/constrants/app_colors.dart';
import 'package:ontrain/core/constrants/app_size.dart';

/// Shown instead of the app when the build has no Supabase credentials.
///
/// The values are compile-time constants, so a user cannot recover from this
/// screen: the app has to be rebuilt with `--dart-define` (or
/// `--dart-define-from-file`).
class ConfigErrorScreen extends StatelessWidget {
  const ConfigErrorScreen({super.key, this.config = AppConfig.fromEnvironment});

  /// The configuration to inspect. Defaults to the values compiled into the
  /// running build; tests inject their own.
  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.greyAqua,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.semiLarge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Banner(),
                  const SizedBox(height: AppSizes.semiLarge),
                  const Text(
                    'This build has no Supabase credentials, so the app cannot sign in.',
                    style: TextStyle(
                      fontSize: AppSizes.regular,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.gray800,
                    ),
                  ),
                  const SizedBox(height: AppSizes.little),
                  const Text(
                    'They are read at build time. No project URL or key is stored '
                    'in the repository.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.gray600,
                    ),
                  ),
                  const SizedBox(height: AppSizes.semiLarge),
                  const _SectionLabel('Missing build values'),
                  const SizedBox(height: AppSizes.little),
                  Wrap(
                    spacing: AppSizes.little,
                    runSpacing: AppSizes.little,
                    children: [
                      for (final key in config.missingKeys)
                        _MissingKeyChip(defineKey: key),
                    ],
                  ),
                  const SizedBox(height: AppSizes.semiLarge),
                  const _SectionLabel('Fix it'),
                  const SizedBox(height: AppSizes.small),
                  const _Step(
                    number: 1,
                    title: 'Copy the template and fill in your project values.',
                    code: 'cp .env.example .env',
                  ),
                  const _Step(
                    number: 2,
                    title: 'Run the app with that file.',
                    code: 'flutter run --dart-define-from-file=.env',
                  ),
                  const SizedBox(height: AppSizes.regular),
                  const _Note(
                    'For CI or one-off builds you can pass the values directly: '
                    '--dart-define=SUPABASE_URL=... '
                    '--dart-define=SUPABASE_ANON_KEY=...',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.semiLarge),
      decoration: BoxDecoration(
        gradient: AppGradients.brand,
        borderRadius: BorderRadius.circular(AppSizes.radius),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.settings_suggest_outlined,
            color: AppColors.light,
            size: 32,
          ),
          const SizedBox(width: AppSizes.regular),
          Expanded(
            child: Text(
              'Supabase is not configured',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.light,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 15,
          decoration: BoxDecoration(
            color: AppColors.aquaTeal,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: AppSizes.little),
        Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppColors.aquaTeal,
          ),
        ),
      ],
    );
  }
}

class _MissingKeyChip extends StatelessWidget {
  const _MissingKeyChip({required this.defineKey});

  final String defineKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.little),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Text(
        defineKey,
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.error,
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.title, required this.code});

  final int number;
  final String title;
  final String code;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.regular),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.aquaTeal,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.light,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: AppColors.gray800,
                  ),
                ),
                const SizedBox(height: AppSizes.little),
                _CodeBlock(code),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  const _CodeBlock(this.code);

  final String code;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.gray900,
        borderRadius: BorderRadius.circular(AppSizes.little),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SelectableText(
          code,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            color: AppColors.mintLight,
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 16, color: AppColors.gray500),
        const SizedBox(width: AppSizes.little),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.gray500,
            ),
          ),
        ),
      ],
    );
  }
}
