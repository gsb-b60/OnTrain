// Guards the release identity and signing setup on the native platforms.
//
// These files are not exercised by the widget suite otherwise, so a stray
// `flutter create` or merge could silently bring back `com.example.ontrain`.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _applicationId = 'com.gsb.ontrain';

String _read(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path is missing');
  return file.readAsStringSync();
}

void main() {
  group('release application id', () {
    test('Android namespace, applicationId and MainActivity agree', () {
      final gradle = _read('android/app/build.gradle.kts');

      expect(gradle, contains('namespace = "$_applicationId"'));
      expect(gradle, contains('applicationId = "$_applicationId"'));
      expect(gradle, isNot(contains('com.example.ontrain')));

      final activity = _read(
        'android/app/src/main/kotlin/com/gsb/ontrain/MainActivity.kt',
      );
      expect(activity, contains('package $_applicationId'));
    });

    test('iOS and macOS bundle identifiers use the shared application id', () {
      final ios = _read('ios/Runner.xcodeproj/project.pbxproj');
      expect(ios, contains('PRODUCT_BUNDLE_IDENTIFIER = $_applicationId;'));
      expect(
        ios,
        contains('PRODUCT_BUNDLE_IDENTIFIER = $_applicationId.RunnerTests;'),
      );
      expect(ios, isNot(contains('com.example.ontrain')));
      expect(ios, isNot(contains('"iPhone Developer"')));

      final macos = _read('macos/Runner/Configs/AppInfo.xcconfig');
      expect(macos, contains('PRODUCT_BUNDLE_IDENTIFIER = $_applicationId'));
      expect(macos, isNot(contains('com.example')));
    });

    test('desktop application identifiers match', () {
      final linux = _read('linux/CMakeLists.txt');
      expect(linux, contains('set(APPLICATION_ID "$_applicationId")'));

      final windows = _read('windows/runner/Runner.rc');
      expect(windows, isNot(contains('com.example')));
    });
  });

  group('release documentation', () {
    test('README documents upload key handling and iOS signing steps', () {
      final readme = _read('README.md');

      for (final expected in [
        '## Release Builds and Signing',
        'tool/release/create_upload_keystore.dart',
        'tool/release/verify_release_signature.dart',
        'tool/release/check_release_readiness.dart',
        'android/key.properties',
        'upload-keystore.jks',
        'back them up together',
        'flutter build appbundle --release',
        'development team',
        'flutter build ipa --release',
      ]) {
        expect(
          readme,
          contains(expected),
          reason: 'README.md is missing $expected',
        );
      }
    });
  });

  group('iOS privacy strings', () {
    test('Info.plist declares camera and photo library usage descriptions', () {
      final plist = _read('ios/Runner/Info.plist');

      for (final key in [
        'NSCameraUsageDescription',
        'NSPhotoLibraryUsageDescription',
      ]) {
        final match = RegExp(
          '<key>$key</key>\\s*<string>([^<]+)</string>',
        ).firstMatch(plist);
        expect(match, isNotNull, reason: '$key is missing from Info.plist');
        expect(
          match!.group(1)!.trim(),
          isNotEmpty,
          reason: '$key needs a real description, not a placeholder',
        );
      }
    });
  });

  group('Android upload signing', () {
    test('the key file is gitignored and the template lists every key', () {
      final gitignore = _read('android/.gitignore');
      expect(gitignore, contains('key.properties'));
      expect(gitignore, contains('*.jks'));

      final template = _read('android/key.properties.example');
      for (final key in [
        'storeFile',
        'storePassword',
        'keyAlias',
        'keyPassword',
      ]) {
        expect(template, contains('$key='));
      }
    });

    test('release builds prefer the upload key and keep a debug fallback', () {
      final gradle = _read('android/app/build.gradle.kts');

      expect(gradle, contains('rootProject.file("key.properties")'));
      expect(gradle, contains('signingConfigs.getByName("release")'));
      expect(gradle, contains('signingConfigs.getByName("debug")'));
      expect(gradle, isNot(contains('TODO: Add your own signing config')));
    });
  });
}
