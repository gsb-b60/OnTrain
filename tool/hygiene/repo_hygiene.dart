// Repository hygiene checks that keep the issue #9 fixes from regressing.
//
// The checks are deliberately dependency-free so they can run both from the
// CLI (`tool/hygiene/check_repo_hygiene.dart`) and from the test suite.
import 'dart:convert';
import 'dart:io';

/// Raised when the hygiene check itself cannot inspect the repository.
class HygieneException implements Exception {
  const HygieneException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A single hygiene problem found in the repository.
class HygieneViolation {
  const HygieneViolation({
    required this.path,
    required this.message,
    this.line,
  });

  final String path;
  final String message;
  final int? line;

  @override
  String toString() {
    final location = line == null ? path : '$path:$line';
    return '$location: $message';
  }
}

/// One named hygiene check and the violations it found.
class HygieneCheck {
  const HygieneCheck(this.name, this.violations);

  final String name;
  final List<HygieneViolation> violations;

  bool get passed => violations.isEmpty;
}

/// Result of running every repository hygiene check.
class HygieneReport {
  const HygieneReport(this.checks);

  final List<HygieneCheck> checks;

  bool get passed => checks.every((check) => check.passed);

  int get violationCount =>
      checks.fold(0, (total, check) => total + check.violations.length);

  List<String> formatLines() {
    final lines = <String>['Repository hygiene check'];
    for (final check in checks) {
      lines.add('  ${check.passed ? 'PASS' : 'FAIL'}  ${check.name}');
      for (final violation in check.violations) {
        lines.add('        - $violation');
      }
    }
    lines.add(
      passed
          ? 'Repository hygiene check passed (${checks.length} checks).'
          : 'Repository hygiene check failed: $violationCount violation(s).',
    );
    return lines;
  }
}

/// Signature of the process runner used by the hygiene checks, injectable in
/// tests.
typedef HygieneProcessRunner =
    Future<ProcessResult> Function(
      String executable,
      List<String> arguments, {
      String? workingDirectory,
    });

Future<ProcessResult> defaultHygieneProcessRunner(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) {
  return Process.run(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    runInShell: Platform.isWindows,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
}

const Set<String> _binaryExtensions = {
  '.png',
  '.jpg',
  '.jpeg',
  '.gif',
  '.webp',
  '.ico',
  '.ttf',
  '.otf',
  '.woff',
  '.woff2',
  '.pdf',
  '.jar',
  '.zip',
  '.jks',
  '.keystore',
  '.aab',
  '.apk',
};

const List<String> _mustBeIgnored = [
  '.env',
  '.env.local',
  '.env.production',
  'docs/database/db-test-accounts.local.sql',
  'docs/database/local/seed.sql',
  'android/build/outputs/release.aab',
  'build/web/index.html',
  'android/key.properties',
  'android/upload-keystore.jks',
];

const List<String> _mustStayTracked = [
  '.env.example',
  'docs/database/db-test-accounts.local.sql.example',
];

final List<CredentialPattern> _credentialPatterns = [
  CredentialPattern(
    'hardcoded Supabase project URL',
    RegExp(r'https://[a-z0-9]{15,}\.supabase\.co'),
  ),
  CredentialPattern(
    'legacy test-project reference',
    RegExp(['ctihmfzq', 'fohihmsngcjl'].join()),
  ),
  CredentialPattern(
    'hardcoded Supabase publishable key',
    RegExp(['sb_', 'pub', 'lishable_', r'[A-Za-z0-9_-]{10,}'].join()),
  ),
  CredentialPattern(
    'hardcoded JWT credential',
    RegExp(['eyJhbG', 'ciOi', r'[A-Za-z0-9_-]{20,}'].join()),
  ),
  CredentialPattern(
    'plaintext test-account password',
    RegExp(['Test', '123456'].join()),
  ),
];

class CredentialPattern {
  const CredentialPattern(this.description, this.pattern);

  final String description;
  final RegExp pattern;
}

/// Returns the paths tracked by git in [root], normalized to `/` separators.
Future<List<String>> listTrackedFiles({
  required Directory root,
  HygieneProcessRunner runner = defaultHygieneProcessRunner,
}) async {
  final result = await runner('git', const [
    'ls-files',
    '-z',
  ], workingDirectory: root.path);
  if (result.exitCode != 0) {
    throw HygieneException(
      'git ls-files failed (exit ${result.exitCode}): ${result.stderr}',
    );
  }
  final output = result.stdout as String;
  return output
      .split('\u0000')
      .where((path) => path.isNotEmpty)
      .map((path) => path.replaceAll('\\', '/'))
      .toList();
}

/// Runs all repository hygiene checks against [root].
///
/// [trackedFiles] can be supplied to check a fixture without a git checkout.
/// Set [verifyIgnoreRules] to false only for fixtures that have no `.gitignore`.
Future<HygieneReport> checkRepository({
  required Directory root,
  List<String>? trackedFiles,
  bool verifyIgnoreRules = true,
  HygieneProcessRunner runner = defaultHygieneProcessRunner,
}) async {
  final tracked = trackedFiles == null
      ? await listTrackedFiles(root: root, runner: runner)
      : trackedFiles.map((path) => path.replaceAll('\\', '/')).toList();

  final pdfViolations = <HygieneViolation>[];
  final buildViolations = <HygieneViolation>[];
  final localFileViolations = <HygieneViolation>[];
  final credentialViolations = <HygieneViolation>[];

  for (final path in tracked) {
    if (path.toLowerCase().endsWith('.pdf')) {
      pdfViolations.add(
        HygieneViolation(
          path: path,
          message:
              'design/asset PDFs must not be tracked; attach them to a '
              'release or wiki instead',
        ),
      );
    }
    if (_isBuildOutput(path)) {
      buildViolations.add(
        HygieneViolation(
          path: path,
          message: 'generated build output must not be tracked',
        ),
      );
    }
    if (_isLocalOnlyFile(path)) {
      localFileViolations.add(
        HygieneViolation(
          path: path,
          message:
              'local env/seed/signing files must stay untracked '
              '(keep a *.example template instead)',
        ),
      );
    }
    _scanCredentials(root, path, credentialViolations);
  }

  final ignoreViolations = verifyIgnoreRules
      ? await _checkIgnoreRules(root, runner)
      : <HygieneViolation>[];

  return HygieneReport([
    HygieneCheck('no tracked design PDFs', pdfViolations),
    HygieneCheck('no tracked build output', buildViolations),
    HygieneCheck(
      'no tracked local config, seed or signing files',
      localFileViolations,
    ),
    HygieneCheck(
      'no committed credentials in tracked files',
      credentialViolations,
    ),
    HygieneCheck(
      'gitignore covers local env, seed, build and signing files',
      ignoreViolations,
    ),
  ]);
}

Future<List<HygieneViolation>> _checkIgnoreRules(
  Directory root,
  HygieneProcessRunner runner,
) async {
  final violations = <HygieneViolation>[];

  Future<int> checkIgnore(String path) async {
    final result = await runner('git', [
      'check-ignore',
      '--no-index',
      '-q',
      '--',
      path,
    ], workingDirectory: root.path);
    return result.exitCode;
  }

  for (final path in _mustBeIgnored) {
    final exitCode = await checkIgnore(path);
    if (exitCode == 0) continue;
    violations.add(
      HygieneViolation(
        path: path,
        message: exitCode == 1
            ? 'expected to be gitignored but is not'
            : 'git check-ignore failed with exit code $exitCode',
      ),
    );
  }

  for (final path in _mustStayTracked) {
    final exitCode = await checkIgnore(path);
    if (exitCode == 1) continue;
    violations.add(
      HygieneViolation(
        path: path,
        message: exitCode == 0
            ? 'tracked template is accidentally gitignored'
            : 'git check-ignore failed with exit code $exitCode',
      ),
    );
  }

  return violations;
}

bool _isBuildOutput(String path) {
  if (path == 'build' || path.startsWith('build/')) return true;
  if (path.contains('/build/') || path.endsWith('/build')) return true;
  for (final directory in ['.dart_tool', 'coverage']) {
    if (path == directory ||
        path.startsWith('$directory/') ||
        path.contains('/$directory/')) {
      return true;
    }
  }
  return false;
}

bool _isLocalOnlyFile(String path) {
  final name = path.split('/').last;
  if (name == '.env') return true;
  if (name.startsWith('.env.') && name != '.env.example') return true;
  if (name.endsWith('.local.sql')) return true;
  if (path.startsWith('docs/database/local/')) return true;
  if (name == 'key.properties') return true;
  if (name.endsWith('.jks') || name.endsWith('.keystore')) return true;
  return false;
}

void _scanCredentials(
  Directory root,
  String path,
  List<HygieneViolation> violations,
) {
  final extensionIndex = path.lastIndexOf('.');
  final extension = extensionIndex == -1
      ? ''
      : path.substring(extensionIndex).toLowerCase();
  if (_binaryExtensions.contains(extension)) return;

  final file = File(_resolve(root, path));
  if (!file.existsSync()) return;
  final bytes = file.readAsBytesSync();
  if (_looksBinary(bytes)) return;

  final lines = utf8.decode(bytes, allowMalformed: true).split('\n');
  for (var index = 0; index < lines.length; index++) {
    final line = lines[index];
    for (final pattern in _credentialPatterns) {
      if (!pattern.pattern.hasMatch(line)) continue;
      violations.add(
        HygieneViolation(
          path: path,
          line: index + 1,
          message:
              '${pattern.description} found; use --dart-define/.env or a '
              'gitignored local file instead',
        ),
      );
      break;
    }
  }
}

bool _looksBinary(List<int> bytes) {
  final limit = bytes.length < 8192 ? bytes.length : 8192;
  for (var index = 0; index < limit; index++) {
    if (bytes[index] == 0) return true;
  }
  return false;
}

String _resolve(Directory root, String relativePath) {
  final segments = relativePath.split('/');
  return [
    root.path.replaceAll(RegExp(r'[\\/]+$'), ''),
    ...segments,
  ].join(Platform.pathSeparator);
}
