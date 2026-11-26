// fledge SessionStart hook: prints a one-line status per open feature,
// read from docs/features/*/*_tracker.md, so every fresh session knows
// where work stands, and says when fledge's hooks are off in a Flutter app
// (skills-only mode: no stack profile, an unreadable one, or an unknown
// mode). Prints nothing when there is nothing to say.
import 'dart:io';

import 'lib/profile.dart';
import 'lib/worktree.dart';

Future<void> main() async {
  final root =
      Platform.environment['CLAUDE_PROJECT_DIR'] ?? Directory.current.path;
  final profile = Profile.load(root);
  // Baseline for the stop-gate: changes already here aren't this turn's.
  if (profile.guarded) await rememberWorktree(root);

  if (File('$root/pubspec.yaml').existsSync()) {
    final status = _status(root, profile);
    if (status != null) stdout.writeln(status);
  }

  final features = Directory('$root/docs/features');
  if (!features.existsSync()) exit(0);

  final lines = <String>[];
  final dirs = features.listSync().whereType<Directory>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final dir in dirs) {
    final name = dir.uri.pathSegments.where((s) => s.isNotEmpty).last;
    final tracker = File('${dir.path}/${name}_tracker.md');
    if (!tracker.existsSync()) continue;

    final rows = _rows(tracker.readAsLinesSync());
    if (rows.isEmpty) continue;
    final done = rows.where((r) => r.status == 'done').length;
    if (done == rows.length) continue;

    final doing = rows.where((r) => r.status == 'doing').firstOrNull;
    final blocked = rows.where((r) => r.status == 'blocked').firstOrNull;
    final next = rows.where((r) => r.status == 'todo').firstOrNull;
    final now = doing != null
        ? 'doing #${doing.id} ${doing.title}'
        : blocked != null
        ? 'BLOCKED #${blocked.id} ${blocked.title}'
        : 'next #${next?.id} ${next?.title}';
    lines.add('- $name: $done/${rows.length} done · $now');
  }

  if (lines.isEmpty) exit(0);
  stdout
    ..writeln(
      'fledge · open features (continue with /fledge:next-task <feature>):',
    )
    ..writeln(lines.join('\n'));
}

/// Why the hooks are off, when the user should know. Null when they are on,
/// or off because the user chose `"mode": "skills"`.
String? _status(String root, Profile profile) {
  switch (profile.file) {
    case ProfileFile.missing:
      // Rules from an older new-app (before 0.5 there was no profile).
      if (File('$root/.claude/rules/principles.md').existsSync()) {
        return "fledge · this app has fledge rules but no .claude/fledge.json "
            "(set up before fledge 0.5), so fledge's hooks are off: no "
            'auto-format, rule checks or stop-gate. Tell the user once: run '
            '/fledge:adapt to turn them back on.';
      }
      return "fledge · skills-only mode: no .claude/fledge.json, so fledge's "
          'hooks are off (no auto-format, rule checks or stop-gate) and the '
          "skills follow the app's own code. Tell the user once: for the "
          "guardrails, run /fledge:adapt, which fits them to this app's stack.";
    case ProfileFile.unreadable:
      final why = (profile.note ?? '.claude/fledge.json unreadable')
          .replaceFirst(', using defaults', '');
      return "fledge · $why, so fledge's hooks are off until it is fixed. "
          'Tell the user once.';
    case ProfileFile.read:
      if (profile.mode == 'full' || profile.mode == 'skills') return null;
      return 'fledge · unknown "mode": "${profile.mode}" in '
          ".claude/fledge.json (use \"full\" or \"skills\"), so fledge's hooks "
          'are off. Tell the user once.';
  }
}

typedef _Row = ({String id, String title, String status});

/// Table rows like `| 3 | Login screen | todo | note |`.
List<_Row> _rows(List<String> lines) {
  final rows = <_Row>[];
  for (final line in lines) {
    final cells = line.split('|').map((c) => c.trim()).toList();
    if (cells.length < 5 || int.tryParse(cells[1]) == null) continue;
    rows.add((id: cells[1], title: cells[2], status: cells[3].toLowerCase()));
  }
  return rows;
}
