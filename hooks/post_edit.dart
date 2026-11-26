// fledge PostToolUse hook: after Claude edits a .dart file, auto-fix and
// format it, regenerate freezed/json code when needed, analyze it, and run
// the fledge rule checks (lib/checks.dart).
// Problems go to stderr with exit code 2, which Claude sees and fixes.
// Skills-only mode (no readable .claude/fledge.json with "mode": "full"):
// does nothing.
import 'dart:convert';
import 'dart:io';

import 'lib/checks.dart';
import 'lib/toolchain.dart';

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
      !isCheckable(path) ||
      !File(path).existsSync()) {
    exit(0);
  }

  final root = _packageRoot(File(path).parent);
  final profile = _profile(root);
  if (!profile.guarded) exit(0);
  if (root == null) {
    _checkRules(path, null, profile); // No package: rule checks only.
    exit(0);
  }

  // Auto-fix what the linter can fix itself, then format.
  await runDart(root, ['fix', '--apply', path]);
  await runDart(root, ['format', path]);

  final source = File(path).readAsStringSync();
  final needsCodegen = RegExp(r'''part\s+['"][^'"]+\.(freezed|g)\.dart['"]''')
      .hasMatch(source);
  if (needsCodegen) {
    final gen = await runDart(root, [
      'run',
      'build_runner',
      'build',
      '--delete-conflicting-outputs',
    ]);
    if (gen.exitCode != 0) {
      stderr.writeln('build_runner failed after editing $path:');
      stderr.writeln(_tail('${gen.stdout}\n${gen.stderr}'));
      exit(2);
    }
  }

  final analyze = await runDart(root, ['analyze', '--fatal-infos', path]);
  if (analyze.exitCode != 0) {
    stderr.writeln('dart analyze found issues in $path (fix them now):');
    stderr.writeln(_tail('${analyze.stdout}'));
    exit(2);
  }
  _checkRules(path, root, profile);
  exit(0);
}

/// Exits with code 2 when the file breaks a fledge rule.
void _checkRules(String path, String? root, Profile profile) {
  // Rules match on the path inside the package (lib/..., test/...).
  final abs = File(path).absolute.path;
  final rel = root != null && abs.startsWith(root)
      ? abs.substring(root.length + 1)
      : path;
  final findings = checkSource(
    rel,
    File(path).readAsStringSync(),
    profile: profile,
  );
  if (findings.isEmpty) return;
  stderr
    ..writeln(
      'fledge rule check found issues in $path (fix them now, or add '
      '`// fledge:allow` with a reason if the rule truly does not fit):',
    )
    ..writeln(findings.join('\n'));
  exit(2);
}

/// The app's stack profile: next to its pubspec.yaml, else in the project
/// Claude Code was started in. Neither: skills-only mode.
Profile _profile(String? root) {
  final project = Platform.environment['CLAUDE_PROJECT_DIR'];
  for (final dir in [root, project]) {
    if (dir == null) continue;
    if (File('$dir/.claude/fledge.json').existsSync()) return Profile.load(dir);
  }
  return const Profile(file: ProfileFile.missing);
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
