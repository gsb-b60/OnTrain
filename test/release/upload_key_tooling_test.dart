// Unit tests for the release signing tools in tool/release/.
//
// The tools shell out to keytool/apksigner, so the tests inject fake process
// runners and cover the command construction, generated files and parsing.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/create_upload_keystore.dart';
import '../../tool/release/release_signing.dart';
import '../../tool/release/verify_release_signature.dart';

final String _fingerprintA = List.filled(32, 'ab').join();
final String _fingerprintB = List.filled(32, 'cd').join();

String _colonize(String hex) {
  final buffer = StringBuffer();
  for (var index = 0; index < hex.length; index += 2) {
    if (index > 0) buffer.write(':');
    buffer.write(hex.substring(index, index + 2).toUpperCase());
  }
  return buffer.toString();
}

class _Call {
  _Call(this.executable, this.arguments, this.environment);

  final String executable;
  final List<String> arguments;
  final Map<String, String>? environment;
}

ProcessRunner _fakeRunner(
  List<_Call> calls,
  ProcessResult Function(_Call call) handler,
) {
  return (
    String executable,
    List<String> arguments, {
    Map<String, String>? environment,
  }) async {
    final call = _Call(executable, List.unmodifiable(arguments), environment);
    calls.add(call);
    return handler(call);
  };
}

Directory _createTempRepo() {
  final root = Directory.systemTemp.createTempSync('ontrain-release-tools-');
  Directory(joinPath(root.path, 'android')).createSync(recursive: true);
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  return root;
}

void main() {
  group('upload password and key.properties', () {
    test('generates a 32-character alphanumeric password', () {
      final first = generateUploadPassword();
      final second = generateUploadPassword();

      expect(first, hasLength(32));
      expect(first, matches(RegExp(r'^[A-Za-z0-9]{32}$')));
      expect(second, hasLength(32));
      expect(second, isNot(equals(first)));
    });

    test('build and parse key.properties round-trip', () {
      final content = buildKeyProperties(
        storeFile: 'upload-keystore.jks',
        storePassword: 'store=pass',
        keyAlias: 'upload',
        keyPassword: 'keypass',
      );
      final parsed = parseKeyProperties(content);

      expect(parsed['storeFile'], 'upload-keystore.jks');
      expect(parsed['storePassword'], 'store=pass');
      expect(parsed['keyAlias'], 'upload');
      expect(parsed['keyPassword'], 'keypass');
    });

    test('rejects malformed lines', () {
      expect(
        () => parseKeyProperties('storeFile'),
        throwsA(isA<ReleaseToolException>()),
      );
    });

    test('readKeyProperties reports missing files and keys', () {
      final root = _createTempRepo();
      final properties = File(joinPath(root.path, 'android/key.properties'));

      expect(
        () => readKeyProperties(properties),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('create_upload_keystore.dart'),
          ),
        ),
      );

      properties.writeAsStringSync('storeFile=upload-keystore.jks\n');
      expect(
        () => readKeyProperties(properties),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('storePassword, keyAlias, keyPassword'),
          ),
        ),
      );
    });

    test('normalizes and formats SHA-256 fingerprints', () {
      expect(
        normalizeFingerprint(_colonize(_fingerprintA).toUpperCase()),
        _fingerprintA,
      );
      expect(formatFingerprint(_fingerprintA), _colonize(_fingerprintA));
    });
  });

  group('fingerprint parsing', () {
    test('reads a keytool SHA256 fingerprint', () {
      final output =
          'Alias name: upload\nCertificate fingerprints:\n'
          '\t SHA256: ${_colonize(_fingerprintA)}\n';

      expect(parseKeytoolSha256(output), _fingerprintA);
      expect(parseKeytoolSha256('SHA256: AB:CD'), isNull);
      expect(parseKeytoolSha256('nothing here'), isNull);
    });

    test('reads apksigner signer digests from old and new output formats', () {
      final legacy =
          'Verifies\nVerified using v2 scheme: true\n'
          'Signer #1 certificate DN: CN=OnTrain Upload\n'
          'Signer #1 certificate SHA-256 digest: $_fingerprintA\n';
      final current =
          'Verifies\n'
          'V2 Signer: certificate DN: CN=OnTrain Upload, OU=Release, O=GSB, C=VN\n'
          'V2 Signer: certificate SHA-256 digest: $_fingerprintA\n';

      expect(parseApksignerSha256(legacy), [_fingerprintA]);
      expect(parseApksignerSha256(current), [_fingerprintA]);
      expect(parseApksignerSha256('Verifies\n'), isEmpty);
    });
  });

  group('createUploadKey', () {
    test('generates keytool arguments, key.properties and returns the '
        'fingerprint', () async {
      final root = _createTempRepo();
      final calls = <_Call>[];
      String? generatedPassword;
      final runner = _fakeRunner(calls, (call) {
        if (call.arguments.contains('-genkeypair')) {
          generatedPassword = call.environment?['ONTRAIN_STORE_PASSWORD'];
          expect(call.environment?['ONTRAIN_KEY_PASSWORD'], generatedPassword);
          return ProcessResult(0, 0, '', 'Generating 2,048 bit RSA key pair');
        }
        if (call.arguments.contains('-list')) {
          return ProcessResult(
            0,
            0,
            'Alias name: upload\nSHA256: ${_colonize(_fingerprintA)}',
            '',
          );
        }
        fail('Unexpected call: ${call.executable} ${call.arguments}');
      });

      final result = await createUploadKey(
        repoRoot: root,
        random: Random(7),
        runner: runner,
      );

      expect(result.alias, 'upload');
      expect(result.sha256Fingerprint, _fingerprintA);
      expect(
        result.keystoreFile.path,
        joinPath(joinPath(root.path, 'android'), 'upload-keystore.jks'),
      );
      expect(
        result.propertiesFile.path,
        joinPath(joinPath(root.path, 'android'), 'key.properties'),
      );
      expect(result.propertiesFile.existsSync(), isTrue);

      final properties = parseKeyProperties(
        result.propertiesFile.readAsStringSync(),
      );
      expect(properties['storeFile'], 'upload-keystore.jks');
      expect(properties['keyAlias'], 'upload');
      expect(properties['storePassword'], generatedPassword);
      expect(properties['keyPassword'], generatedPassword);
      expect(generatedPassword, hasLength(32));

      final keytoolCall = calls.first;
      expect(keytoolCall.executable, 'keytool');
      expect(
        keytoolCall.arguments,
        containsAll(<String>[
          '-genkeypair',
          '-storetype',
          'PKCS12',
          '-alias',
          'upload',
          '-keyalg',
          'RSA',
          '-keysize',
          '2048',
          '-validity',
          '10000',
          '-dname',
          uploadKeyDistinguishedName,
          '-storepass:env',
          '-keypass:env',
        ]),
      );
      expect(
        keytoolCall.arguments.join(' '),
        isNot(contains(generatedPassword!)),
      );
    });

    test('refuses to overwrite existing key material', () async {
      final root = _createTempRepo();
      final properties = File(
        joinPath(joinPath(root.path, 'android'), 'key.properties'),
      )..writeAsStringSync('storeFile=upload-keystore.jks\n');
      final calls = <_Call>[];
      final runner = _fakeRunner(calls, (_) {
        fail('keytool must not run when key material already exists');
      });

      await expectLater(
        createUploadKey(repoRoot: root, runner: runner),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('Refusing to overwrite'),
          ),
        ),
      );
      expect(properties.existsSync(), isTrue);
      expect(calls, isEmpty);
    });

    test('cleans up when keytool fails', () async {
      final root = _createTempRepo();
      final runner = _fakeRunner([], (call) {
        if (call.arguments.contains('-genkeypair')) {
          return ProcessResult(0, 1, '', 'keytool: alias already exists');
        }
        fail('Unexpected call: ${call.executable} ${call.arguments}');
      });

      await expectLater(
        createUploadKey(repoRoot: root, runner: runner),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('keytool failed'),
          ),
        ),
      );
      final android = joinPath(root.path, 'android');
      expect(File(joinPath(android, 'key.properties')).existsSync(), isFalse);
      expect(
        File(joinPath(android, 'upload-keystore.jks')).existsSync(),
        isFalse,
      );
    });

    test(
      'uses an absolute storeFile when the keystore is outside android/',
      () async {
        final root = _createTempRepo();
        final runner = _fakeRunner([], (call) {
          if (call.arguments.contains('-list')) {
            return ProcessResult(
              0,
              0,
              'SHA256: ${_colonize(_fingerprintA)}',
              '',
            );
          }
          return ProcessResult(0, 0, '', '');
        });

        final result = await createUploadKey(
          repoRoot: root,
          options: const UploadKeySetupOptions(
            keystorePath: 'keys/upload-key.jks',
            alias: 'release',
          ),
          runner: runner,
        );

        final properties = parseKeyProperties(
          result.propertiesFile.readAsStringSync(),
        );
        expect(isAbsolutePath(properties['storeFile']!), isTrue);
        expect(
          properties['storeFile']!.replaceAll('\\', '/'),
          endsWith('/keys/upload-key.jks'),
        );
        expect(properties['keyAlias'], 'release');
      },
    );
  });

  group('checkReleaseSignature', () {
    late Directory root;
    late File keystoreFile;
    late File aab;
    late File apk;

    setUp(() {
      root = _createTempRepo();
      final android = joinPath(root.path, 'android');
      keystoreFile = File(joinPath(android, 'upload-keystore.jks'))
        ..writeAsBytesSync([1, 2, 3]);
      File(joinPath(android, 'key.properties')).writeAsStringSync(
        buildKeyProperties(
          storeFile: 'upload-keystore.jks',
          storePassword: 'store-pass',
          keyAlias: 'upload',
          keyPassword: 'key-pass',
        ),
      );
      aab = File(joinPath(root.path, 'app-release.aab'))..writeAsBytesSync([1]);
      apk = File(joinPath(root.path, 'app-release.apk'))..writeAsBytesSync([1]);
    });

    ProcessResult keytoolList(_Call call) {
      expect(call.executable, 'keytool');
      expect(call.arguments, contains('-list'));
      expect(call.arguments, contains('-storepass:env'));
      expect(call.environment?['ONTRAIN_STORE_PASSWORD'], 'store-pass');
      expect(call.arguments.join(' '), isNot(contains('store-pass')));
      return ProcessResult(
        0,
        0,
        'Alias name: upload\nSHA256: ${_colonize(_fingerprintA)}',
        '',
      );
    }

    test('matches an AAB signed with the upload key', () async {
      final calls = <_Call>[];
      final runner = _fakeRunner(calls, (call) {
        if (call.arguments.contains('-list')) return keytoolList(call);
        if (call.arguments.contains('-printcert')) {
          expect(call.arguments, contains(aab.path));
          return ProcessResult(
            0,
            0,
            'Certificate fingerprints:\n'
                '\t SHA256: ${_colonize(_fingerprintA)}\n',
            '',
          );
        }
        fail('Unexpected call: ${call.executable} ${call.arguments}');
      });

      final result = await checkReleaseSignature(
        artifact: aab,
        repoRoot: root,
        apksignerPath: null,
        runner: runner,
      );

      expect(result.isMatch, isTrue);
      expect(result.expectedFingerprint, _fingerprintA);
      expect(result.actualFingerprints, [_fingerprintA]);
      expect(result.keystore.path, keystoreFile.path);
      expect(result.alias, 'upload');
    });

    test('reports a mismatch when the artifact uses another key', () async {
      final runner = _fakeRunner([], (call) {
        if (call.arguments.contains('-list')) return keytoolList(call);
        return ProcessResult(0, 0, 'SHA256: ${_colonize(_fingerprintB)}', '');
      });

      final result = await checkReleaseSignature(
        artifact: aab,
        repoRoot: root,
        apksignerPath: null,
        runner: runner,
      );

      expect(result.isMatch, isFalse);
      expect(result.actualFingerprints, [_fingerprintB]);
    });

    test('verifies an APK with apksigner when available', () async {
      final calls = <_Call>[];
      final runner = _fakeRunner(calls, (call) {
        if (call.arguments.contains('-list')) return keytoolList(call);
        expect(call.executable, 'apksigner');
        expect(call.arguments, ['verify', '--print-certs', apk.path]);
        return ProcessResult(
          0,
          0,
          'Verifies\nSigner #1 certificate SHA-256 digest: $_fingerprintA\n',
          '',
        );
      });

      final result = await checkReleaseSignature(
        artifact: apk,
        repoRoot: root,
        apksignerPath: 'apksigner',
        runner: runner,
      );

      expect(result.isMatch, isTrue);
      expect(result.actualFingerprints, [_fingerprintA]);
    });

    test(
      'falls back to keytool for APKs when apksigner is unavailable',
      () async {
        final runner = _fakeRunner([], (call) {
          if (call.arguments.contains('-list')) return keytoolList(call);
          expect(call.arguments, contains('-printcert'));
          return ProcessResult(0, 0, 'SHA256: ${_colonize(_fingerprintA)}', '');
        });

        final result = await checkReleaseSignature(
          artifact: apk,
          repoRoot: root,
          apksignerPath: null,
          runner: runner,
        );

        expect(result.isMatch, isTrue);
      },
    );

    test('surfaces apksigner verification errors', () async {
      final runner = _fakeRunner([], (call) {
        if (call.arguments.contains('-list')) return keytoolList(call);
        return ProcessResult(0, 1, '', 'DOES NOT VERIFY');
      });

      await expectLater(
        checkReleaseSignature(
          artifact: apk,
          repoRoot: root,
          apksignerPath: 'apksigner',
          runner: runner,
        ),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('DOES NOT VERIFY'),
          ),
        ),
      );
    });

    test('requires key.properties and a supported artifact type', () async {
      final missingProperties = File(
        joinPath(joinPath(root.path, 'android'), 'missing.properties'),
      );
      await expectLater(
        checkReleaseSignature(
          artifact: aab,
          repoRoot: root,
          propertiesFile: missingProperties,
          runner: _fakeRunner([], (_) => fail('runner must not be called')),
        ),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('does not exist'),
          ),
        ),
      );

      final otherArtifact = File(joinPath(root.path, 'app-release.zip'))
        ..writeAsBytesSync([1]);
      await expectLater(
        checkReleaseSignature(
          artifact: otherArtifact,
          repoRoot: root,
          runner: _fakeRunner([], keytoolList),
        ),
        throwsA(
          isA<ReleaseToolException>().having(
            (error) => error.message,
            'message',
            contains('Unsupported artifact'),
          ),
        ),
      );
    });
  });

  group('release tooling docs', () {
    test('README documents both release signing tools', () {
      final readme = File('README.md').readAsStringSync();
      expect(readme, contains('tool/release/create_upload_keystore.dart'));
      expect(readme, contains('tool/release/verify_release_signature.dart'));
    });
  });
}
