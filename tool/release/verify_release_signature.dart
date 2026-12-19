// Verifies that a built release APK or AAB is signed with the upload key from
// android/key.properties rather than the debug fallback:
//
//   dart run tool/release/verify_release_signature.dart \
//     build/app/outputs/bundle/release/app-release.aab
import 'dart:io';

import 'release_signing.dart';

const String _usage = '''
Usage: dart run tool/release/verify_release_signature.dart <artifact> [options]

Checks that <artifact> (.apk or .aab) is signed by the certificate in
android/key.properties. Exits non-zero when the artifact used another key
(for example the debug fallback used when key.properties is missing).

Options:
  --properties <path>  key.properties path (default: android/key.properties)
  -h, --help           Show this help

Relative paths are resolved from the repository root.''';

class SignatureCheckResult {
  const SignatureCheckResult({
    required this.artifact,
    required this.keystore,
    required this.alias,
    required this.expectedFingerprint,
    required this.actualFingerprints,
  });

  final File artifact;
  final File keystore;
  final String alias;
  final String expectedFingerprint;
  final List<String> actualFingerprints;

  bool get isMatch =>
      actualFingerprints.isNotEmpty &&
      actualFingerprints.every(
        (fingerprint) => fingerprint == expectedFingerprint,
      );
}

Future<SignatureCheckResult> checkReleaseSignature({
  required File artifact,
  required Directory repoRoot,
  File? propertiesFile,
  String? apksignerPath,
  ProcessRunner runner = defaultProcessRunner,
}) async {
  if (!artifact.existsSync()) {
    throw ReleaseToolException('Artifact not found: ${artifact.path}');
  }
  final root = repoRoot.absolute;
  final androidDirectory = Directory(joinPath(root.path, 'android'));
  final resolvedProperties =
      propertiesFile ?? File(joinPath(androidDirectory.path, 'key.properties'));
  final properties = readKeyProperties(resolvedProperties);
  final keystore = resolveStoreFile(androidDirectory, properties['storeFile']!);
  if (!keystore.existsSync()) {
    throw ReleaseToolException(
      'Upload keystore not found at ${keystore.path}. Check storeFile in '
      '${resolvedProperties.path}.',
    );
  }

  final expectedFingerprint = await readKeystoreFingerprint(
    keystore: keystore,
    alias: properties['keyAlias']!,
    storePassword: properties['storePassword']!,
    runner: runner,
  );
  final actualFingerprints = await readArtifactFingerprints(
    artifact: artifact,
    apksignerPath: apksignerPath,
    runner: runner,
  );

  return SignatureCheckResult(
    artifact: artifact,
    keystore: keystore,
    alias: properties['keyAlias']!,
    expectedFingerprint: expectedFingerprint,
    actualFingerprints: actualFingerprints,
  );
}

Future<List<String>> readArtifactFingerprints({
  required File artifact,
  required String? apksignerPath,
  required ProcessRunner runner,
}) async {
  final lowerPath = artifact.path.toLowerCase();
  if (!lowerPath.endsWith('.apk') && !lowerPath.endsWith('.aab')) {
    throw ReleaseToolException(
      'Unsupported artifact ${artifact.path}: expected an .apk or .aab file.',
    );
  }

  if (lowerPath.endsWith('.apk') && apksignerPath != null) {
    final result = await runner(apksignerPath, [
      'verify',
      '--print-certs',
      artifact.path,
    ]);
    if (result.exitCode != 0) {
      throw ReleaseToolException(
        'apksigner could not verify ${artifact.path}:\n'
        '${describeProcessResult(result)}',
      );
    }
    final digests = parseApksignerSha256('${result.stdout}\n${result.stderr}');
    if (digests.isEmpty) {
      throw ReleaseToolException(
        'Could not read any signer certificate from ${artifact.path}.',
      );
    }
    return digests;
  }

  final result = await runner('keytool', [
    '-J-Duser.language=en',
    '-J-Duser.country=US',
    '-printcert',
    '-jarfile',
    artifact.path,
  ]);
  if (result.exitCode != 0) {
    throw ReleaseToolException(
      'keytool could not read the signature of ${artifact.path}:\n'
      '${describeProcessResult(result)}',
    );
  }
  final digest = parseKeytoolSha256('${result.stdout}\n${result.stderr}');
  if (digest == null) {
    throw ReleaseToolException(
      'Could not read the signer certificate from ${artifact.path}.',
    );
  }
  return [digest];
}

Future<void> main(List<String> args) async {
  try {
    if (args.contains('--help') || args.contains('-h')) {
      stdout.writeln(_usage);
      return;
    }
    final parsed = _parseArgs(args);
    final repoRoot = findRepoRoot();
    final result = await checkReleaseSignature(
      artifact: resolvePath(repoRoot, parsed.artifactPath),
      repoRoot: repoRoot,
      propertiesFile: parsed.propertiesPath == null
          ? null
          : resolvePath(repoRoot, parsed.propertiesPath!),
      apksignerPath: findApksigner(),
    );

    if (!result.isMatch) {
      stderr
        ..writeln('Signature mismatch for ${result.artifact.path}')
        ..writeln(
          '  Upload key (${result.keystore.path}): '
          '${formatFingerprint(result.expectedFingerprint)}',
        );
      for (final fingerprint in result.actualFingerprints) {
        stderr.writeln('  Artifact signer: ${formatFingerprint(fingerprint)}');
      }
      stderr.writeln(
        'The artifact was not signed with the upload key. If it was built '
        'without ${result.keystore.path}, Gradle fell back to the debug keystore '
        'and the artifact cannot be uploaded to Google Play.',
      );
      exitCode = 1;
      return;
    }

    stdout
      ..writeln(
        'Verified: ${result.artifact.path} is signed with the upload key.',
      )
      ..writeln('  Keystore: ${result.keystore.path}')
      ..writeln('  Alias:    ${result.alias}')
      ..writeln('  SHA-256:  ${formatFingerprint(result.expectedFingerprint)}');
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

class _VerifyArgs {
  const _VerifyArgs({required this.artifactPath, this.propertiesPath});

  final String artifactPath;
  final String? propertiesPath;
}

_VerifyArgs _parseArgs(List<String> args) {
  String? artifactPath;
  String? propertiesPath;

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
    if (argument == '--properties') {
      propertiesPath = nextValue(argument);
    } else if (argument.startsWith('-')) {
      throw ReleaseToolException('Unknown option: $argument\n\n$_usage');
    } else if (artifactPath == null) {
      artifactPath = argument;
    } else {
      throw ReleaseToolException('Unexpected argument: $argument\n\n$_usage');
    }
    index += 1;
  }

  if (artifactPath == null) {
    throw ReleaseToolException('Missing artifact path.\n\n$_usage');
  }
  return _VerifyArgs(
    artifactPath: artifactPath,
    propertiesPath: propertiesPath,
  );
}
