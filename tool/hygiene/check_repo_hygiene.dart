// Runs the repository hygiene checks from the command line or CI:
//
//   dart run tool/hygiene/check_repo_hygiene.dart [--root <path>]
//
// Exits non-zero when a tracked credential, design PDF, build artifact,
// local-only env/seed/signing file, or a missing ignore rule is found.
import 'dart:io';

import 'repo_hygiene.dart';

const String _usage = '''
Usage: dart run tool/hygiene/check_repo_hygiene.dart [options]

Checks that the repository has no tracked credentials, design PDFs, build
output or local env/seed/signing files, and that .gitignore still covers them.

Options:
  --root <path>  Repository root to inspect (default: current directory)
  -h, --help     Show this help''';

Future<void> main(List<String> args) async {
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

  try {
    final report = await checkRepository(root: root);
    stdout.writeln(report.formatLines().join('\n'));
    if (!report.passed) exitCode = 1;
  } on HygieneException catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  }
}
