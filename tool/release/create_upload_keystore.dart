// Creates the Android upload keystore and android/key.properties for release
// builds. Run from the repository root:
//
//   dart run tool/release/create_upload_keystore.dart
//
// The generated files are gitignored. The script refuses to overwrite existing
// key material because replacing an upload key breaks updates to an existing
// Google Play listing.
import 'dart:io';
import 'dart:math';

import 'release_signing.dart';

const String _storePasswordEnv = 'ONTRAIN_STORE_PASSWORD';
const String _keyPasswordEnv = 'ONTRAIN_KEY_PASSWORD';

const String _usage =
    '''
Usage: dart run tool/release/create_upload_keystore.dart [options]

Generates android/upload-keystore.jks and android/key.properties with a random
password. Both files are gitignored and must be backed up together.

Options:
  --keystore <path>      Keystore path (default: android/$uploadKeystoreFileName)
  --properties <path>    Properties path (default: android/key.properties)
  --alias <alias>        Key alias (default: $uploadKeyAlias)
  --dname <name>         Certificate distinguished name
  -h, --help             Show this help

Relative paths are resolved from the repository root.''';

class UploadKeySetupOptions {
  const UploadKeySetupOptions({
    this.keystorePath,
    this.propertiesPath,
    this.alias = uploadKeyAlias,
    this.distinguishedName = uploadKeyDistinguishedName,
  });

  final String? keystorePath;
  final String? propertiesPath;
  final String alias;
  final String distinguishedName;
}

class UploadKeySetupResult {
  const UploadKeySetupResult({
    required this.keystoreFile,
    required this.propertiesFile,
    required this.alias,
    required this.sha256Fingerprint,
  });

  final File keystoreFile;
  final File propertiesFile;
  final String alias;
  final String sha256Fingerprint;
}

Future<UploadKeySetupResult> createUploadKey({
  required Directory repoRoot,
  UploadKeySetupOptions options = const UploadKeySetupOptions(),
  Random? random,
  ProcessRunner runner = defaultProcessRunner,
}) async {
  final root = repoRoot.absolute;
  final androidDirectory = Directory(joinPath(root.path, 'android'));
  if (!androidDirectory.existsSync()) {
    throw ReleaseToolException(
      'No android/ directory found under ${root.path}. Run from the OnTrain '
      'repository.',
    );
  }

  final keystoreFile = resolvePath(
    root,
    options.keystorePath ?? 'android/$uploadKeystoreFileName',
  );
  final propertiesFile = resolvePath(
    root,
    options.propertiesPath ?? 'android/key.properties',
  );

  final existing = [
    if (keystoreFile.existsSync()) keystoreFile.path,
    if (propertiesFile.existsSync()) propertiesFile.path,
  ];
  if (existing.isNotEmpty) {
    throw ReleaseToolException(
      'Refusing to overwrite existing upload key material: '
      '${existing.join(', ')}.\n'
      'Back up and move the existing files first if you really need a new key.',
    );
  }

  await _ensureGitIgnored(root, keystoreFile);
  await _ensureGitIgnored(root, propertiesFile);

  final password = generateUploadPassword(random);
  final storeFileValue =
      relativePathWithin(androidDirectory, keystoreFile) ?? keystoreFile.path;

  final result = await runner(
    'keytool',
    [
      '-J-Duser.language=en',
      '-J-Duser.country=US',
      '-genkeypair',
      '-v',
      '-keystore',
      keystoreFile.path,
      '-storetype',
      'PKCS12',
      '-alias',
      options.alias,
      '-keyalg',
      'RSA',
      '-keysize',
      '2048',
      '-validity',
      '$uploadKeyValidityDays',
      '-dname',
      options.distinguishedName,
      '-storepass:env',
      _storePasswordEnv,
      '-keypass:env',
      _keyPasswordEnv,
    ],
    environment: {_storePasswordEnv: password, _keyPasswordEnv: password},
  );
  if (result.exitCode != 0) {
    if (keystoreFile.existsSync()) keystoreFile.deleteSync();
    throw ReleaseToolException(
      'keytool failed (exit ${result.exitCode}):\n'
      '${describeProcessResult(result)}',
    );
  }

  try {
    propertiesFile.parent.createSync(recursive: true);
    propertiesFile.writeAsStringSync(
      buildKeyProperties(
        storeFile: storeFileValue,
        storePassword: password,
        keyAlias: options.alias,
        keyPassword: password,
      ),
      flush: true,
    );
    _restrictPermissions(keystoreFile);
    _restrictPermissions(propertiesFile);
  } catch (_) {
    if (propertiesFile.existsSync()) propertiesFile.deleteSync();
    if (keystoreFile.existsSync()) keystoreFile.deleteSync();
    rethrow;
  }

  final fingerprint = await readKeystoreFingerprint(
    keystore: keystoreFile,
    alias: options.alias,
    storePassword: password,
    runner: runner,
  );

  return UploadKeySetupResult(
    keystoreFile: keystoreFile,
    propertiesFile: propertiesFile,
    alias: options.alias,
    sha256Fingerprint: fingerprint,
  );
}

Future<void> _ensureGitIgnored(Directory repoRoot, File target) async {
  final relative = relativePathWithin(repoRoot, target);
  if (relative == null) return; // Outside the repository: cannot be committed.

  final ProcessResult result;
  try {
    result = await Process.run(
      'git',
      ['check-ignore', '-q', '--', relative],
      workingDirectory: repoRoot.path,
      runInShell: Platform.isWindows,
    );
  } on ProcessException {
    return; // git is unavailable; the default paths are already gitignored.
  }
  if (result.exitCode == 0) return;
  if (result.exitCode == 1) {
    throw ReleaseToolException(
      'Refusing to write secrets to $relative: the path is not gitignored. '
      'Add an ignore rule before creating the upload key.',
    );
  }
  // Exit 128 (or another error) means this is not a git checkout; there is
  // nothing to accidentally commit.
}

void _restrictPermissions(File file) {
  if (Platform.isWindows) return;
  Process.runSync('chmod', ['600', file.path]);
}

Future<void> main(List<String> args) async {
  try {
    if (args.contains('--help') || args.contains('-h')) {
      stdout.writeln(_usage);
      return;
    }
    final options = _parseArgs(args);
    final repoRoot = findRepoRoot();
    final result = await createUploadKey(repoRoot: repoRoot, options: options);

    stdout
      ..writeln('Created Android upload key:')
      ..writeln('  Keystore:   ${result.keystoreFile.path}')
      ..writeln('  Properties: ${result.propertiesFile.path}')
      ..writeln('  Alias:      ${result.alias}')
      ..writeln('  SHA-256:    ${formatFingerprint(result.sha256Fingerprint)}')
      ..writeln('')
      ..writeln(
        'The random password is stored only in ${result.propertiesFile.path}.',
      )
      ..writeln(
        'Back up the keystore and key.properties together now; losing them '
        'blocks updates to an existing Play listing.',
      )
      ..writeln('')
      ..writeln('Next:')
      ..writeln(
        '  flutter build appbundle --release --dart-define-from-file=.env',
      )
      ..writeln(
        '  dart run tool/release/verify_release_signature.dart '
        'build/app/outputs/bundle/release/app-release.aab',
      );
  } on ReleaseToolException catch (error) {
    stderr.writeln('Error: ${error.message}');
    exitCode = 1;
  } on ProcessException catch (error) {
    stderr.writeln(
      'Error: could not run ${error.executable}: ${error.message}',
    );
    exitCode = 1;
  }
}

UploadKeySetupOptions _parseArgs(List<String> args) {
  String? keystorePath;
  String? propertiesPath;
  var alias = uploadKeyAlias;
  var distinguishedName = uploadKeyDistinguishedName;

  var index = 0;
  String nextValue(String option) {
    if (index + 1 >= args.length) {
      throw ReleaseToolException('Missing value for $option.\n\n$_usage');
    }
    index += 1;
    return args[index];
  }

  while (index < args.length) {
    final argument = args[index];
    if (argument == '--keystore') {
      keystorePath = nextValue(argument);
    } else if (argument == '--properties') {
      propertiesPath = nextValue(argument);
    } else if (argument == '--alias') {
      alias = nextValue(argument);
    } else if (argument == '--dname') {
      distinguishedName = nextValue(argument);
    } else {
      throw ReleaseToolException('Unknown option: $argument\n\n$_usage');
    }
    index += 1;
  }

  return UploadKeySetupOptions(
    keystorePath: keystorePath,
    propertiesPath: propertiesPath,
    alias: alias,
    distinguishedName: distinguishedName,
  );
}
