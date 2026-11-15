// fledge PostToolUse hook: after Claude edits a .dart file, auto-fix and
// format it, regenerate freezed/json code when needed, and analyze it.
// Problems go to stderr with exit code 2, which Claude sees and fixes.
import 'dart:convert';
import 'dart:io';

Future<void> main() async {
  final Object? input;
  try {
    input = jsonDecode(await stdin.transform(utf8.decoder).join());
  } on FormatException {
    exit(0); // Not our input shape; never block Claude over it.
  }
  final toolInput = input is Map ? input['tool_input'] : null;
  final path = toolInput is Map ? toolInput['file_path'] as String? : null;

  if (path == null ||
      !path.endsWith('.dart') ||
      path.endsWith('.g.dart') ||
      path.endsWith('.freezed.dart') ||
      !File(path).existsSync()) {
    exit(0);
  }

  final root = _packageRoot(File(path).parent);
  if (root == null) exit(0);

  final dart = Platform.resolvedExecutable;
  // Auto-fix what the linter can fix itself, then format.
  await Process.run(dart, ['fix', '--apply', path], workingDirectory: root);
  await Process.run(dart, ['format', path], workingDirectory: root);

  final source = File(path).readAsStringSync();
  final needsCodegen = RegExp(
    r'''part\s+['"][^'"]+\.(freezed|g)\.dart['"]''',
  ).hasMatch(source);
  if (needsCodegen) {
    final gen = await Process.run(dart, [
      'run',
      'build_runner',
      'build',
      '--delete-conflicting-outputs',
    ], workingDirectory: root);
    if (gen.exitCode != 0) {
      stderr.writeln('build_runner failed after editing $path:');
      stderr.writeln(_tail('${gen.stdout}\n${gen.stderr}'));
      exit(2);
    }
  }

  final analyze = await Process.run(dart, [
    'analyze',
    '--fatal-infos',
    path,
  ], workingDirectory: root);
  if (analyze.exitCode != 0) {
    stderr.writeln('dart analyze found issues in $path (fix them now):');
    stderr.writeln(_tail('${analyze.stdout}'));
    exit(2);
  }
  exit(0);
}

/// Nearest folder above [dir] that has a pubspec.yaml.
String? _packageRoot(Directory dir) {
  var current = dir.absolute;
  while (true) {
    if (File('${current.path}${Platform.pathSeparator}pubspec.yaml')
        .existsSync()) {
      return current.path;
    }
    final parent = current.parent;
    if (parent.path == current.path) return null;
    current = parent;
  }
}

/// Last lines only, so a big failure doesn't flood the context.
String _tail(String text, [int lines = 30]) {
  final all = text.trim().split('\n');
  return all.length <= lines
      ? all.join('\n')
      : all.sublist(all.length - lines).join('\n');
}
