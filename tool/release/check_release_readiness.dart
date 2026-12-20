// Audits the release configuration from the command line or CI:
//
//   dart run tool/release/check_release_readiness.dart [--root <path>]
//
// Exits non-zero when a release setting regressed (application id, signing
// identity, privacy strings or the release guide). Manual steps that need
// per-machine secrets (Android upload key, iOS development team) are reported
// as ACTION lines without failing the audit.
import 'dart:io';

import 'release_readiness.dart';

const String _usage = '''
Usage: dart run tool/release/check_release_readiness.dart [options]

Audits the Android/iOS release configuration and lists the manual steps that
cannot live in the repository.

Options:
  --root <path>  Repository root to inspect (default: current directory)
  -h, --help     Show this help''';

void main(List<String> args) {
  var root = Directory.current;

  for (var index = 0; index < args.length; index++) {
    final argument = args[index];
    if (argument == '-h' || argument == '--help') {
      stdout.writeln(_usage);
      return;
    }
    if (argument == '--root') {
      if (index + 1 >= args.length) {
        stderr.writeln('Missing value for --root.\n\n$_usage');
        exitCode = 2;
        return;
      }
      root = Directory(args[++index]);
      continue;
    }
    stderr.writeln('Unknown argument: $argument\n\n$_usage');
    exitCode = 2;
    return;
  }

  final report = checkReleaseReadiness(root: root);
  stdout.writeln(report.formatLines().join('\n'));
  if (!report.passed) exitCode = 1;
}
