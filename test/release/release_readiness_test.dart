// Tests for the release configuration audit in tool/release/.
//
// The audit guards the issue #7 release blockers that can be checked without
// signing credentials: application ids, iOS signing identity, privacy
// descriptions and the release guide.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/release/release_readiness.dart';

const String _validGradle = '''
namespace = "com.gsb.ontrain"
applicationId = "com.gsb.ontrain"
''';

const String _validPbxproj = '''
"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "Apple Development";
PRODUCT_BUNDLE_IDENTIFIER = com.gsb.ontrain;
PRODUCT_BUNDLE_IDENTIFIER = com.gsb.ontrain.RunnerTests;
''';

const String _validPlist = '''
<key>NSCameraUsageDescription</key>
<string>OnTrain uses the camera to take a profile photo.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>OnTrain accesses your photo library so you can choose a profile photo.</string>
''';

const String _validReadme = '''
## Release Builds and Signing
dart run tool/release/create_upload_keystore.dart
dart run tool/release/verify_release_signature.dart
android/key.properties
upload-keystore.jks
back them up together
flutter build appbundle --release
flutter build ipa --release
Select a development team for the Runner target in Xcode.
''';

Directory _createTempRepo() {
  final root = Directory.systemTemp.createTempSync('ontrain-release-audit-');
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  return root;
}

void _writeFile(Directory root, String relativePath, String content) {
  final file = File(
    [root.path, ...relativePath.split('/')].join(Platform.pathSeparator),
  );
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}

void _writeValidRepo(Directory root) {
  _writeFile(root, 'android/app/build.gradle.kts', _validGradle);
  _writeFile(
    root,
    'android/app/src/main/kotlin/com/gsb/ontrain/MainActivity.kt',
    'package com.gsb.ontrain\n',
  );
  _writeFile(root, 'ios/Runner.xcodeproj/project.pbxproj', _validPbxproj);
  _writeFile(root, 'ios/Runner/Info.plist', _validPlist);
  _writeFile(root, 'README.md', _validReadme);
}

ReleaseCheck _checkNamed(ReleaseReadinessReport report, String namePrefix) {
  return report.checks.firstWhere((check) => check.name.startsWith(namePrefix));
}

void main() {
  test('current repository passes release configuration checks', () {
    final report = checkReleaseReadiness(root: Directory.current);

    expect(report.passed, isTrue, reason: report.formatLines().join('\n'));
    expect(report.checks, hasLength(7));
    expect(report.failedCount, 0);
    expect(report.formatLines().last, contains('Release configuration passed'));
    expect(
      _checkNamed(report, 'Android application id').status,
      ReleaseCheckStatus.pass,
    );
    expect(
      _checkNamed(report, 'iOS bundle identifiers').status,
      ReleaseCheckStatus.pass,
    );
    expect(
      _checkNamed(report, 'iOS signing identity').status,
      ReleaseCheckStatus.pass,
    );
    expect(
      _checkNamed(report, 'iOS Info.plist').status,
      ReleaseCheckStatus.pass,
    );
    expect(_checkNamed(report, 'README.md').status, ReleaseCheckStatus.pass);
  });

  test('reports missing upload key and iOS team as manual actions', () {
    final root = _createTempRepo();
    _writeValidRepo(root);

    final report = checkReleaseReadiness(root: root);
    final lines = report.formatLines().join('\n');

    expect(report.passed, isTrue);
    expect(report.passedCount, 5);
    expect(report.failedCount, 0);
    expect(report.actionCount, 2);
    expect(_checkNamed(report, 'Android upload key').label, 'ACTION');
    expect(_checkNamed(report, 'iOS development team').label, 'ACTION');
    expect(lines, contains('ACTION  Android upload key is not configured'));
    expect(lines, contains('ACTION  iOS development team is not selected'));
    expect(
      report.formatLines().last,
      'Release configuration passed (5 checks, 2 manual actions remaining).',
    );

    final withOneAction = ReleaseReadinessReport([
      ...report.checks.where(
        (check) => check.name != 'iOS development team is not selected',
      ),
      ReleaseCheck.pass('placeholder'),
    ]);
    expect(
      withOneAction.formatLines().last,
      'Release configuration passed (6 checks, 1 manual action remaining).',
    );
  });

  test('clears manual actions when a key and team are configured', () {
    final root = _createTempRepo();
    _writeValidRepo(root);
    _writeFile(
      root,
      'android/key.properties',
      'storeFile=upload-keystore.jks\n',
    );
    _writeFile(
      root,
      'ios/Runner.xcodeproj/project.pbxproj',
      '$_validPbxproj\nDEVELOPMENT_TEAM = ABC1234567;\n',
    );

    final report = checkReleaseReadiness(root: root);

    expect(report.passed, isTrue);
    expect(report.passedCount, 7);
    expect(report.actionCount, 0);
    expect(
      _checkNamed(report, 'Android upload key').status,
      ReleaseCheckStatus.pass,
    );
    expect(
      _checkNamed(report, 'iOS development team').status,
      ReleaseCheckStatus.pass,
    );
    expect(
      report.formatLines().last,
      'Release configuration passed (7 checks).',
    );
  });

  test('flags regressions in the Android application id', () {
    final root = _createTempRepo();
    _writeValidRepo(root);
    _writeFile(
      root,
      'android/app/build.gradle.kts',
      'namespace = "com.example.ontrain"\napplicationId = "com.example.ontrain"\n',
    );
    File(
      [
        root.path,
        ...'android/app/src/main/kotlin/com/gsb/ontrain/MainActivity.kt'.split(
          '/',
        ),
      ].join(Platform.pathSeparator),
    ).deleteSync();

    final report = checkReleaseReadiness(root: root);
    final android = _checkNamed(report, 'Android application id');

    expect(report.passed, isFalse);
    expect(android.status, ReleaseCheckStatus.fail);
    expect(android.details.join('\n'), contains('com.example.ontrain'));
    expect(android.details.join('\n'), contains('MainActivity.kt is missing'));
    expect(report.formatLines().join('\n'), contains('FAIL  Android'));
  });

  test('flags regressions in the iOS project and privacy strings', () {
    final root = _createTempRepo();
    _writeValidRepo(root);
    _writeFile(root, 'ios/Runner.xcodeproj/project.pbxproj', '''
"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "iPhone Developer";
PRODUCT_BUNDLE_IDENTIFIER = com.example.ontrain;
''');
    _writeFile(root, 'ios/Runner/Info.plist', '''
<key>NSCameraUsageDescription</key>
<string>  </string>
''');

    final report = checkReleaseReadiness(root: root);

    expect(report.passed, isFalse);
    expect(
      _checkNamed(report, 'iOS bundle identifiers').status,
      ReleaseCheckStatus.fail,
    );
    final identity = _checkNamed(report, 'iOS signing identity');
    expect(identity.status, ReleaseCheckStatus.fail);
    expect(identity.details.join('\n'), contains('iPhone Developer'));
    final privacy = _checkNamed(report, 'iOS Info.plist');
    expect(privacy.status, ReleaseCheckStatus.fail);
    expect(
      privacy.details,
      contains('NSCameraUsageDescription has an empty description'),
    );
    expect(
      privacy.details,
      contains('NSPhotoLibraryUsageDescription is missing'),
    );
  });

  test('flags a missing release guide', () {
    final root = _createTempRepo();
    _writeValidRepo(root);
    _writeFile(root, 'README.md', '# OnTrain\n');

    final report = checkReleaseReadiness(root: root);
    final guide = _checkNamed(report, 'README.md');

    expect(report.passed, isFalse);
    expect(guide.status, ReleaseCheckStatus.fail);
    expect(
      guide.details,
      contains('README.md does not mention ## Release Builds and Signing'),
    );
    expect(
      guide.details,
      contains('README.md does not explain selecting an iOS development team'),
    );
  });
}
