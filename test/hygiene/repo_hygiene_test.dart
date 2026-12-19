// Tests for the repository hygiene guard in tool/hygiene/.
//
// The guard protects the issue #9 fixes: no hardcoded Supabase credentials,
// no committed test passwords, no tracked build output or design PDFs, and
// local env/seed/signing files stay gitignored.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/hygiene/repo_hygiene.dart';

Directory _createTempRoot() {
  final root = Directory.systemTemp.createTempSync('ontrain-hygiene-');
  addTearDown(() => root.deleteSync(recursive: true));
  return root;
}

void _writeFile(Directory root, String relativePath, String content) {
  final file = File(
    [root.path, ...relativePath.split('/')].join(Platform.pathSeparator),
  );
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

HygieneCheck _checkNamed(HygieneReport report, String namePrefix) {
  return report.checks.firstWhere((check) => check.name.startsWith(namePrefix));
}

void main() {
  test('current repository passes every hygiene check', () async {
    final report = await checkRepository(root: Directory.current);

    expect(report.passed, isTrue, reason: report.formatLines().join('\n'));
    expect(report.checks, hasLength(5));
    expect(report.violationCount, 0);
    expect(report.formatLines().last, contains('passed'));
  });

  test('app entry point reads Supabase config from the build environment', () {
    final mainSource = File('lib/main.dart').readAsStringSync();

    expect(mainSource, contains('AppConfig.fromEnvironment'));
    expect(mainSource, isNot(contains('supabase.co')));
    expect(mainSource, isNot(contains(['sb_', 'pub'].join())));
  });

  test('flags tracked PDFs, build output and local-only files', () async {
    final root = _createTempRoot();
    _writeFile(root, 'docs/design.pdf', 'pdf');
    _writeFile(root, 'android/build/reports/report.html', '<html></html>');
    _writeFile(root, 'build/web/index.html', '<html></html>');
    _writeFile(root, '.env', 'SUPABASE_URL=https://example.invalid');
    _writeFile(root, 'docs/database/db-test-accounts.local.sql', 'select 1;');
    _writeFile(root, 'android/key.properties', 'storePassword=secret');
    _writeFile(root, '.env.example', 'SUPABASE_URL=');

    final report = await checkRepository(
      root: root,
      trackedFiles: const [
        'docs/design.pdf',
        'android/build/reports/report.html',
        'build/web/index.html',
        '.env',
        '.env.example',
        'docs/database/db-test-accounts.local.sql',
        'android/key.properties',
      ],
      verifyIgnoreRules: false,
    );

    expect(report.passed, isFalse);
    expect(
      _checkNamed(report, 'no tracked design PDFs').violations.single.path,
      'docs/design.pdf',
    );
    expect(
      _checkNamed(
        report,
        'no tracked build output',
      ).violations.map((violation) => violation.path),
      unorderedEquals([
        'android/build/reports/report.html',
        'build/web/index.html',
      ]),
    );
    expect(
      _checkNamed(
        report,
        'no tracked local config',
      ).violations.map((violation) => violation.path),
      unorderedEquals([
        '.env',
        'docs/database/db-test-accounts.local.sql',
        'android/key.properties',
      ]),
    );

    final formatted = report.formatLines().join('\n');
    expect(formatted, contains('FAIL  no tracked design PDFs'));
    expect(formatted, contains('docs/design.pdf'));
    expect(formatted, contains('failed: 6 violation(s)'));
  });

  test('flags hardcoded Supabase credentials and test passwords', () async {
    final root = _createTempRoot();
    final legacyUrl =
        'https://${['ctihmfzq', 'fohihmsngcjl'].join()}.supabase.co';
    final publishableKey = [
      'sb_',
      'pub',
      'lishable_',
      'abcdefghijklmnop',
    ].join();
    final legacyPassword = ['Test', '123456'].join();
    final jwt = [
      'eyJhbG',
      'ciOi',
      'IicJIUzI1NiIsInR5cCI6IkpXVCJ9',
      'abcdefghijklmnopqrstuv',
    ].join();

    _writeFile(root, 'lib/leak.dart', 'const url = "$legacyUrl";\n');
    _writeFile(
      root,
      'docs/leak.md',
      'password: $legacyPassword\nkey: $publishableKey\n',
    );
    _writeFile(root, 'test/fixture.txt', 'token: $jwt\n');
    _writeFile(root, 'lib/clean.dart', 'const ok = true;\n');

    final report = await checkRepository(
      root: root,
      trackedFiles: const [
        'lib/leak.dart',
        'docs/leak.md',
        'test/fixture.txt',
        'lib/clean.dart',
      ],
      verifyIgnoreRules: false,
    );

    final credentials = _checkNamed(report, 'no committed credentials');
    expect(credentials.violations, hasLength(4));
    expect(
      credentials.violations.map((violation) => violation.path),
      isNot(contains('lib/clean.dart')),
    );
    expect(
      credentials.violations.map((v) => '${v.path}:${v.line}'),
      unorderedEquals([
        'lib/leak.dart:1',
        'docs/leak.md:1',
        'docs/leak.md:2',
        'test/fixture.txt:1',
      ]),
    );
    final messages = credentials.violations
        .map((violation) => violation.message)
        .join('\n');
    expect(messages, contains('hardcoded Supabase project URL'));
    expect(messages, contains('hardcoded Supabase publishable key'));
    expect(messages, contains('plaintext test-account password'));
    expect(messages, contains('hardcoded JWT credential'));
  });

  test(
    'flags missing ignore rules and accidentally ignored templates',
    () async {
      final root = _createTempRoot();
      _writeFile(root, '.gitignore', '');
      _writeFile(root, '.env.example', 'SUPABASE_URL=');

      Future<ProcessResult> fakeRunner(
        String executable,
        List<String> arguments, {
        String? workingDirectory,
      }) async {
        final path = arguments.last;
        final ignored = path == '.env' || path == '.env.example';
        return ProcessResult(0, ignored ? 0 : 1, '', '');
      }

      final report = await checkRepository(
        root: root,
        trackedFiles: const ['.env.example'],
        runner: fakeRunner,
      );

      final ignoreCheck = _checkNamed(report, 'gitignore covers');
      expect(ignoreCheck.passed, isFalse);
      expect(
        ignoreCheck.violations.any(
          (violation) =>
              violation.path == '.env.local' &&
              violation.message.contains('expected to be gitignored'),
        ),
        isTrue,
      );
      expect(
        ignoreCheck.violations.any(
          (violation) =>
              violation.path == '.env.example' &&
              violation.message.contains('accidentally gitignored'),
        ),
        isTrue,
      );
    },
  );

  test('lists NUL-separated tracked files and surfaces git failures', () async {
    Future<ProcessResult> fakeRunner(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
    }) async {
      return ProcessResult(0, 0, 'lib/a.dart\u0000docs/b.md\u0000', '');
    }

    final files = await listTrackedFiles(
      root: Directory.current,
      runner: fakeRunner,
    );
    expect(files, ['lib/a.dart', 'docs/b.md']);

    Future<ProcessResult> failingRunner(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
    }) async {
      return ProcessResult(0, 128, '', 'not a git repository');
    }

    await expectLater(
      listTrackedFiles(root: Directory.current, runner: failingRunner),
      throwsA(isA<HygieneException>()),
    );
  });

  test('test-account seed template keeps only a placeholder password', () {
    final template = File(
      'docs/database/db-test-accounts.local.sql.example',
    ).readAsStringSync();
    final legacyPassword = ['Test', '123456'].join();

    expect(template, contains('<set-a-strong-password>'));
    expect(template, isNot(contains(legacyPassword)));
    expect(File('.gitignore').readAsStringSync(), contains('*.local.sql'));
  });
}
