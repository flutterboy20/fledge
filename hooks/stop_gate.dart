// fledge Stop hook, two checks before Claude ends a turn:
//
// 1. Green: when this turn edited a Dart file (lib/, test/), run analyze and
//    the tests for the changed files. Red: Claude is sent back once to fix
//    them (or, when it is red on purpose, to say so); still red on the next
//    stop, the turn ends and the user sees what is red. A turn that edited
//    no Dart file is not checked, so red work the user left in the tree
//    never blocks an unrelated reply. A green result is cached
//    (.dart_tool/fledge/stop_gate.txt).
// 2. Review handoff: if this turn changed files, the last reply must suggest
//    a conventional commit message (fledge never commits by itself). If it
//    doesn't, Claude is sent back once to add it.
//
// Never loops: when Claude is already continuing because of this hook
// (`stop_hook_active`), it only reports.
//
// Skills-only mode (no readable .claude/fledge.json with "mode": "full"):
// does nothing.
import 'dart:convert';
import 'dart:io';

import 'lib/profile.dart';
import 'lib/toolchain.dart';
import 'lib/worktree.dart';

Future<void> main() async {
  Map<String, Object?> input;
  try {
    input = (jsonDecode(await stdin.transform(utf8.decoder).join()) as Map)
        .cast<String, Object?>();
  } on Object {
    exit(0); // Unknown input: never block over it.
  }
  final retried = input['stop_hook_active'] == true;
  final root =
      Platform.environment['CLAUDE_PROJECT_DIR'] ?? Directory.current.path;
  if (!Profile.load(root).guarded) exit(0);

  final files = await changedFiles(root);
  if (files == null) exit(0); // Not a git repo.

  // Which files did this turn touch? Compare each one with the last stop
  // (or with session start, which records it too). No record: all of them.
  final state = await stateFile(root, 'worktree.txt');
  final now = signatureOf(root, files);
  final before = state != null && state.existsSync()
      ? LineSplitter.split(state.readAsStringSync()).toSet()
      : null;
  final touched = [
    for (final p in files)
      if (before == null || !before.contains(signatureOf(root, [p]))) p,
  ];
  final changedThisTurn = touched.isNotEmpty;

  final problems = touched.any(_isSource)
      ? await _greenCheck(root, files)
      : null;
  if (problems != null) {
    // Remembered only after the retry, so the retry still sees this turn's
    // changes, and the next turn starts from here.
    if (retried) _remember(state, now);
    _respond(
      retried,
      block:
          'fledge stop-gate: the changed Dart files are not green yet. '
          'Find the cause (debug skill), fix it, and re-run the check. '
          "Don't weaken tests or silence lints. Red on purpose (a "
          '/fledge:loop stop, or the user asked for a failing test or to '
          "leave it red): don't fix anything; end your reply with what is "
          'red and why.\n\n$problems',
      report: 'fledge stop-gate: still red. Not done yet:\n\n$problems',
    );
    exit(0);
  }

  if (changedThisTurn && !retried && !_suggestsCommit(input)) {
    _remember(state, now);
    _respond(
      false,
      block:
          'fledge: this turn changed files, and fledge never commits by '
          'itself. End your reply with the changed files (`git status '
          '--short`) and a suggested conventional commit message, e.g. '
          '"Left uncommitted for your review. Suggested: `fix(cart): include '
          'the first item`". Do not commit.',
      report: '',
    );
    exit(0);
  }

  _remember(state, now);
  exit(0);
}

void _remember(File? state, String signature) {
  if (state == null) return;
  state
    ..createSync(recursive: true)
    ..writeAsStringSync(signature);
}

void _respond(bool retried, {required String block, required String report}) {
  stdout.writeln(
    jsonEncode(
      retried
          ? {'systemMessage': report}
          : {'decision': 'block', 'reason': block},
    ),
  );
}

/// A conventional commit message in the last reply, like `fix(cart): ...`.
final _commitMessage = RegExp(
  r'\b(feat|fix|refactor|style|test|docs|chore|perf|build|ci)(\([^)\s]+\))?!?: \S',
);

bool _suggestsCommit(Map<String, Object?> input) {
  final text = _lastAssistantText(input);
  // Can't read the reply: don't nag.
  return text == null || _commitMessage.hasMatch(text);
}

String? _lastAssistantText(Map<String, Object?> input) {
  final direct = input['last_assistant_message'];
  if (direct is String) return direct;
  final path = input['transcript_path'];
  if (path is! String || !File(path).existsSync()) return null;
  String? last;
  for (final line in File(path).readAsLinesSync()) {
    try {
      final entry = jsonDecode(line);
      if (entry is! Map || entry['type'] != 'assistant') continue;
      final content = (entry['message'] as Map?)?['content'];
      if (content is! List) continue;
      final text = content
          .whereType<Map<dynamic, dynamic>>()
          .where((c) => c['type'] == 'text')
          .map((c) => '${c['text']}')
          .join('\n');
      if (text.trim().isNotEmpty) last = text;
    } on Object {
      continue; // Partial or unknown line.
    }
  }
  return last;
}

/// Null when green (or nothing to check), else the problems to report.
Future<String?> _greenCheck(String root, List<String> files) async {
  if (!File('$root/pubspec.yaml').existsSync()) return null;
  final changed = files
      .where(_isSource)
      .where((p) => File('$root/$p').existsSync())
      .toList();
  if (changed.isEmpty) return null;

  // Skip when nothing changed since the last green run.
  final signature = signatureOf(root, changed);
  final cache = File('$root/.dart_tool/fledge/stop_gate.txt');
  if (cache.existsSync() && cache.readAsStringSync() == signature) return null;

  final problems = <String>[];
  final analyze = await runDart(root, ['analyze', '--fatal-infos']);
  if (analyze.exitCode != 0) {
    problems.add('analyze:\n${_tail('${analyze.stdout}')}');
  }

  final tests = _testsFor(root, changed);
  if (tests.isNotEmpty) {
    final test = await runFlutter(root, [
      'test',
      '--reporter',
      'failures-only',
      ...tests,
    ]);
    if (test.exitCode != 0) {
      problems.add(
        'tests (${tests.join(', ')}):\n'
        '${_tail('${test.stdout}\n${test.stderr}')}',
      );
    }
  }

  if (problems.isNotEmpty) return problems.join('\n\n');
  cache
    ..createSync(recursive: true)
    ..writeAsStringSync(signature);
  return null;
}

bool _isSource(String p) =>
    p.endsWith('.dart') &&
    !p.endsWith('.g.dart') &&
    !p.endsWith('.freezed.dart') &&
    (p.startsWith('lib/') || p.startsWith('test/'));

/// Changed test files, plus the mirrored test of each changed lib file
/// (lib/a/b.dart -> test/a/b_test.dart) when it exists.
List<String> _testsFor(String root, List<String> changed) {
  final tests = <String>{};
  for (final p in changed) {
    if (p.startsWith('test/') && p.endsWith('_test.dart')) {
      tests.add(p);
    } else if (p.startsWith('lib/')) {
      final mirror = 'test/${p.substring(4, p.length - 5)}_test.dart';
      if (File('$root/$mirror').existsSync()) tests.add(mirror);
    }
  }
  return tests.toList()..sort();
}

String _tail(String text, [int lines = 25]) {
  final all = text.trim().split('\n');
  return all.length <= lines
      ? all.join('\n')
      : all.sublist(all.length - lines).join('\n');
}
