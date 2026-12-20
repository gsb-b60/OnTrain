// Release configuration checks for the issue #7 release blockers.
//
// The audit is dependency-free so it can run from the CLI
// (`tool/release/check_release_readiness.dart`), from the test suite and from
// the screenshot proof tooling.
import 'dart:io';

const String releaseApplicationId = 'com.gsb.ontrain';

/// Status of one release-readiness item.
enum ReleaseCheckStatus { pass, fail, action }

/// One named release-readiness item.
class ReleaseCheck {
  const ReleaseCheck.pass(this.name, {this.details = const []})
    : status = ReleaseCheckStatus.pass;

  const ReleaseCheck.fail(this.name, this.details)
    : status = ReleaseCheckStatus.fail;

  const ReleaseCheck.action(this.name, this.details)
    : status = ReleaseCheckStatus.action;

  final String name;
  final ReleaseCheckStatus status;
  final List<String> details;

  String get label => switch (status) {
    ReleaseCheckStatus.pass => 'PASS',
    ReleaseCheckStatus.fail => 'FAIL',
    ReleaseCheckStatus.action => 'ACTION',
  };
}

/// Result of running every release-readiness check.
class ReleaseReadinessReport {
  const ReleaseReadinessReport(this.checks);

  final List<ReleaseCheck> checks;

  bool get passed =>
      checks.every((check) => check.status != ReleaseCheckStatus.fail);

  int get passedCount =>
      checks.where((check) => check.status == ReleaseCheckStatus.pass).length;

  int get failedCount =>
      checks.where((check) => check.status == ReleaseCheckStatus.fail).length;

  int get actionCount =>
      checks.where((check) => check.status == ReleaseCheckStatus.action).length;

  List<String> formatLines() {
    final lines = <String>['OnTrain release configuration'];
    for (final check in checks) {
      lines.add('  ${check.label}  ${check.name}');
      for (final detail in check.details) {
        lines.add('        - $detail');
      }
    }
    final checkedCount = checks.length - actionCount;
    final actionLabel = actionCount == 1
        ? '1 manual action remaining'
        : '$actionCount manual actions remaining';
    if (passed) {
      final suffix = actionCount == 0 ? '' : ', $actionLabel';
      lines.add('Release configuration passed ($checkedCount checks$suffix).');
    } else {
      final failureLabel = failedCount == 1
          ? '1 check needs attention'
          : '$failedCount checks need attention';
      final suffix = actionCount == 0 ? '' : ' ($actionLabel)';
      lines.add('Release configuration failed: $failureLabel$suffix.');
    }
    return lines;
  }
}

/// Audits the native release configuration and reports steps that need a
/// person (an upload key or an Apple development team) separately.
ReleaseReadinessReport checkReleaseReadiness({required Directory root}) {
  return ReleaseReadinessReport([
    _checkAndroidApplicationId(root),
    _checkIosBundleIdentifiers(root),
    _checkIosSigningIdentity(root),
    _checkIosPrivacyDescriptions(root),
    _checkReleaseGuide(root),
    _checkAndroidUploadKey(root),
    _checkIosDevelopmentTeam(root),
  ]);
}

ReleaseCheck _result(String name, List<String> problems) {
  return problems.isEmpty
      ? ReleaseCheck.pass(name)
      : ReleaseCheck.fail(name, problems);
}

ReleaseCheck _checkAndroidApplicationId(Directory root) {
  final problems = <String>[];
  final gradlePath = 'android/app/build.gradle.kts';
  final gradle = _readText(root, gradlePath);
  if (gradle == null) {
    problems.add('$gradlePath is missing');
  } else {
    if (gradle.contains('com.example.ontrain')) {
      problems.add('$gradlePath still references com.example.ontrain');
    }
    if (!gradle.contains('namespace = "$releaseApplicationId"')) {
      problems.add('namespace is not $releaseApplicationId');
    }
    if (!gradle.contains('applicationId = "$releaseApplicationId"')) {
      problems.add('applicationId is not $releaseApplicationId');
    }
  }

  final activityPath =
      'android/app/src/main/kotlin/${releaseApplicationId.replaceAll('.', '/')}/MainActivity.kt';
  final activity = _readText(root, activityPath);
  if (activity == null) {
    problems.add('$activityPath is missing');
  } else if (!activity.contains('package $releaseApplicationId')) {
    problems.add('MainActivity package is not $releaseApplicationId');
  }

  return _result('Android application id is $releaseApplicationId', problems);
}

ReleaseCheck _checkIosBundleIdentifiers(Directory root) {
  final problems = <String>[];
  final pbxprojPath = 'ios/Runner.xcodeproj/project.pbxproj';
  final pbxproj = _readText(root, pbxprojPath);
  if (pbxproj == null) {
    problems.add('$pbxprojPath is missing');
  } else {
    if (pbxproj.contains('com.example.ontrain')) {
      problems.add('$pbxprojPath still references com.example.ontrain');
    }
    if (!pbxproj.contains(
      'PRODUCT_BUNDLE_IDENTIFIER = $releaseApplicationId;',
    )) {
      problems.add('Runner bundle id is not $releaseApplicationId');
    }
    if (!pbxproj.contains(
      'PRODUCT_BUNDLE_IDENTIFIER = $releaseApplicationId.RunnerTests;',
    )) {
      problems.add(
        'RunnerTests bundle id is not $releaseApplicationId.RunnerTests',
      );
    }
  }

  return _result('iOS bundle identifiers are $releaseApplicationId', problems);
}

ReleaseCheck _checkIosSigningIdentity(Directory root) {
  final problems = <String>[];
  final pbxprojPath = 'ios/Runner.xcodeproj/project.pbxproj';
  final pbxproj = _readText(root, pbxprojPath);
  if (pbxproj == null) {
    problems.add('$pbxprojPath is missing');
  } else {
    if (pbxproj.contains('"iPhone Developer"')) {
      problems.add(
        '$pbxprojPath still uses the deprecated iPhone Developer identity',
      );
    }
    if (!pbxproj.contains(
      '"CODE_SIGN_IDENTITY[sdk=iphoneos*]" = "Apple Development";',
    )) {
      problems.add('iOS signing identity is not Apple Development');
    }
  }

  return _result('iOS signing identity is Apple Development', problems);
}

ReleaseCheck _checkIosPrivacyDescriptions(Directory root) {
  final problems = <String>[];
  final plistPath = 'ios/Runner/Info.plist';
  final plist = _readText(root, plistPath);
  if (plist == null) {
    problems.add('$plistPath is missing');
  } else {
    for (final key in const [
      'NSCameraUsageDescription',
      'NSPhotoLibraryUsageDescription',
    ]) {
      final match = RegExp(
        '<key>$key</key>\\s*<string>([^<]*)</string>',
      ).firstMatch(plist);
      if (match == null) {
        problems.add('$key is missing');
      } else if (match.group(1)!.trim().isEmpty) {
        problems.add('$key has an empty description');
      }
    }
  }

  return _result(
    'iOS Info.plist declares camera and photo library usage descriptions',
    problems,
  );
}

ReleaseCheck _checkReleaseGuide(Directory root) {
  final problems = <String>[];
  final readmePath = 'README.md';
  final readme = _readText(root, readmePath);
  if (readme == null) {
    problems.add('$readmePath is missing');
  } else {
    for (final token in const [
      '## Release Builds and Signing',
      'tool/release/create_upload_keystore.dart',
      'tool/release/verify_release_signature.dart',
      'android/key.properties',
      'upload-keystore.jks',
      'back them up together',
      'flutter build appbundle --release',
      'flutter build ipa --release',
    ]) {
      if (!readme.contains(token)) {
        problems.add('$readmePath does not mention $token');
      }
    }
    if (!readme.toLowerCase().contains('development team')) {
      problems.add(
        '$readmePath does not explain selecting an iOS development team',
      );
    }
  }

  return _result('README.md documents release signing and iOS setup', problems);
}

ReleaseCheck _checkAndroidUploadKey(Directory root) {
  final keyProperties = File(_resolve(root, 'android/key.properties'));
  if (keyProperties.existsSync() && keyProperties.lengthSync() > 0) {
    return const ReleaseCheck.pass('Android upload key is configured');
  }
  return const ReleaseCheck.action('Android upload key is not configured', [
    'run dart run tool/release/create_upload_keystore.dart, then back up '
        'both key files',
  ]);
}

ReleaseCheck _checkIosDevelopmentTeam(Directory root) {
  final pbxproj = _readText(root, 'ios/Runner.xcodeproj/project.pbxproj');
  if (pbxproj != null) {
    final match = RegExp(r'DEVELOPMENT_TEAM = ([^;]+);').firstMatch(pbxproj);
    final team = match?.group(1)?.replaceAll('"', '').trim();
    if (team != null && team.isNotEmpty) {
      return const ReleaseCheck.pass('iOS development team is selected');
    }
  }
  return const ReleaseCheck.action('iOS development team is not selected', [
    'open ios/Runner.xcworkspace in Xcode > Runner > Signing & '
        'Capabilities, pick a team',
  ]);
}

String? _readText(Directory root, String relativePath) {
  final file = File(_resolve(root, relativePath));
  if (!file.existsSync()) return null;
  try {
    return file.readAsStringSync();
  } on FileSystemException {
    return null;
  }
}

String _resolve(Directory root, String relativePath) {
  final segments = relativePath.split('/');
  return [
    root.path.replaceAll(RegExp(r'[\\/]+$'), ''),
    ...segments,
  ].join(Platform.pathSeparator);
}
