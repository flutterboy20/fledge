// fledge SessionStart hook: prints a one-line status per open feature,
// read from docs/features/*/*_tracker.md, so every fresh session knows
// where work stands, and suggests /fledge:adapt in a Flutter app that has no
// stack profile yet. Prints nothing when there is nothing to say.
import 'dart:io';

import 'lib/worktree.dart';

Future<void> main() async {
  final root =
      Platform.environment['CLAUDE_PROJECT_DIR'] ?? Directory.current.path;
  // Baseline for the stop-gate: changes already here aren't this turn's.
  await rememberWorktree(root);

  // A Flutter app fledge hasn't been fitted to yet (installed into an
  // existing app, or set up before stack profiles existed).
  if (File('$root/pubspec.yaml').existsSync() &&
      !File('$root/.claude/fledge.json').existsSync()) {
    stdout.writeln(
      'fledge · not set up for this app yet: no .claude/fledge.json. Until '
      'then the rules and checks assume Cubit/Bloc, go_router and Dio. '
      'Tell the user once: run /fledge:adapt to fit fledge to this app\'s '
      'stack.',
    );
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
