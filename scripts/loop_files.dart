// fledge loop files: which files each /fledge:loop task changed, so the
// commits at Gate B come from recorded facts, not from the model's memory.
//
//   dart loop_files.dart snapshot <state dir> <n>
//   dart loop_files.dart commits  <state dir> [--message "<ticket commit>"]
//
// Run from the app root. snapshot hashes every changed and untracked file
// (`git status`) into <state dir>/.loop/snap-<n>.json (0 = baseline, before
// the first task) and prints {"snapshot", "since", "changed"}: the files that
// differ from the snapshot before it.
//
// commits prints the commit plan as JSON: {"commits": [{"message", "files"}],
// "shared", "late", "mixed", "excluded", "needs"}. A file belongs to the last task that
// changed it (shared: changed by more than one). A task's file changed again
// after the last task (final verify fixes) stays in that task's commit and is
// listed in "late" with the task. `.claude/rules/` and `CLAUDE.md` are
// always excluded: rule lines get their own commit after the task commits. Files dirty at the baseline and never
// changed afterwards are excluded; dirty and changed are mixed (the commit
// holds both). In the state dir, plan and tasks go in the first commit, the
// rest (tracker, state file, shots, demo) in the last. Code changed after the
// last task gets its own commit. A ticket (no <f>_tasks.md) gets one commit.
// "needs" lists excluded files that a committed Dart file imports (package or
// relative import, export, part): a fresh checkout may not build without them.
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

const _usage = '''
Usage:
  loop_files.dart snapshot <state dir> <n>
  loop_files.dart commits  <state dir> [--message "<ticket commit message>"]''';

const _late = -1; // owner of files first changed after the last task

/// Rule files: Gate B commits accepted rule lines on their own.
final _rules = RegExp(r'^(\.claude/rules/|CLAUDE\.md$)');

Future<void> main(List<String> args) async {
  final cmd = args.isEmpty ? '' : args.first;
  final n = args.length > 2 ? int.tryParse(args[2]) : null;
  final ok = cmd == 'snapshot'
      ? n != null && n >= 0
      : cmd == 'commits' && args.length > 1;
  if (!ok) {
    stderr.writeln(_usage);
    exit(64);
  }
  final root = (await _git('.', ['rev-parse', '--show-toplevel'])).trim();
  final dir = _relative(args[1], root);
  final loop = Directory('$root/$dir/.loop');
  final now = await _dirty(root, '$dir/.loop/');
  final snaps = _snapshots(loop);

  if (cmd == 'snapshot') {
    File('${loop.path}/snap-$n.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(jsonEncode(now));
    final before = snaps.keys.where((k) => k < n!).lastOrNull;
    final changed = _changed(before == null ? {} : snaps[before]!, now);
    stdout.writeln(
      jsonEncode({'snapshot': n, 'since': before, 'changed': changed}),
    );
    return;
  }

  final base = snaps[0];
  if (base == null) _fail('No baseline: run `snapshot $dir 0` first.');
  final owner = <String, int>{};
  final touched = <String, List<int>>{};
  var prev = base;
  for (final MapEntry(key: task, value: snap) in snaps.entries.skip(1)) {
    for (final p in _changed(prev, snap)) {
      owner[p] = task;
      (touched[p] ??= []).add(task);
    }
    prev = snap;
  }
  final lateFixes = <String, int>{}; // task file changed after the last task
  for (final p in _changed(prev, now)) {
    final o = owner.putIfAbsent(p, () => _late);
    if (o != _late && !p.startsWith('$dir/') && !_rules.hasMatch(p)) {
      lateFixes[p] = o;
    }
  }

  final f = dir.split('/').last;
  final tasksFile = File('$root/$dir/${f}_tasks.md');
  final ticket = !tasksFile.existsSync();
  final plan = <String>[], docs = <String>[], late = <String>[];
  final excluded = <String>[], mixed = <String>[];
  final tasks = SplayTreeMap<int, List<String>>();
  for (final p in now.keys.toList()..sort()) {
    final o = owner[p];
    if (_rules.hasMatch(p)) {
      excluded.add(p);
    } else if (p.startsWith('$dir/')) {
      final isPlan = p == '$dir/${f}_plan.md' || p == '$dir/${f}_tasks.md';
      final bucket = ticket ? late : (isPlan ? plan : docs);
      bucket.add(p);
    } else if (o == null) {
      excluded.add(p);
    } else {
      if (base.containsKey(p)) mixed.add(p);
      (o == _late ? late : (tasks[o] ??= [])).add(p);
    }
  }

  final titles = ticket ? <int, String>{} : _titles(tasksFile);
  final commits = ticket
      ? [
          {
            'message':
                _opt(args, '--message') ?? 'fix($f): ${f.replaceAll('-', ' ')}',
            'files': [...tasks.values.expand((files) => files), ...late]
              ..sort(),
          },
        ]
      : [
          if (plan.isNotEmpty)
            {'message': 'docs($f): plan feature', 'files': plan},
          for (final MapEntry(key: task, value: files) in tasks.entries)
            {
              'message': 'feat($f): #$task ${titles[task] ?? ''}'.trim(),
              'files': files,
            },
          if (late.isNotEmpty)
            {'message': 'fix($f): final verify fixes', 'files': late},
          if (docs.isNotEmpty)
            {'message': 'docs($f): demo and tracker', 'files': docs},
        ];
  final needs = _needs(
    root,
    (await _git('.', ['rev-parse', '--show-prefix'])).trim(),
    [for (final c in commits) ...c['files'] as List<String>],
    excluded.toSet(),
  );
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'commits': commits.where((c) => (c['files'] as List).isNotEmpty).toList(),
      'shared': [
        for (final MapEntry(key: file, value: by) in touched.entries)
          if (by.length > 1 &&
              now.containsKey(file) &&
              !file.startsWith('$dir/'))
            {'file': file, 'tasks': by},
      ],
      'late': [
        if (!ticket)
          for (final MapEntry(key: file, value: task) in lateFixes.entries)
            if (now.containsKey(file)) {'file': file, 'task': task},
      ],
      'mixed': mixed,
      'excluded': excluded,
      'needs': [
        for (final MapEntry(key: file, value: by) in needs.entries)
          {'file': file, 'by': by},
      ],
    }),
  );
}

/// Excluded files ([left]) that a [committed] Dart file imports, exports or
/// has as a part, each with the committed files that use it. [prefix] is the
/// app folder inside the repo (`git rev-parse --show-prefix`, often empty).
SplayTreeMap<String, List<String>> _needs(
  String root,
  String prefix,
  List<String> committed,
  Set<String> left,
) {
  String read(String p) {
    final file = File('$root/$p');
    return file.existsSync() ? file.readAsStringSync() : '';
  }

  final name = RegExp(
    r'^name:\s*(\S+)',
    multiLine: true,
  ).firstMatch(read('${prefix}pubspec.yaml'))?[1];
  final directive = RegExp(
    r'''^\s*(?:import|export|part)\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  final needs = SplayTreeMap<String, List<String>>();
  for (final file in committed.where((p) => p.endsWith('.dart'))) {
    for (final m in directive.allMatches(read(file))) {
      final uri = m[1]!, own = 'package:$name/';
      final String target;
      if (name != null && uri.startsWith(own)) {
        target = '${prefix}lib/${uri.substring(own.length)}';
      } else if (uri.contains(':')) {
        continue; // dart: and other packages
      } else {
        final folder = file.substring(0, file.lastIndexOf('/') + 1);
        target = _segments('$folder$uri').join('/');
      }
      if (left.contains(target)) (needs[target] ??= []).add(file);
    }
  }
  return needs;
}

/// Every changed, deleted and untracked path (repo-relative) to its blob
/// hash, `deleted`, or `dir` (a nested repo). Paths under [skip] and
/// Marionette's session folders (`.marionette/`) are left out.
Future<Map<String, String>> _dirty(String root, String skip) async {
  final out = await _git(root, [
    'status',
    '--porcelain=v1',
    '-z',
    '--untracked-files=all',
  ]);
  final entries = out.split('\x00');
  final paths = <String>{};
  for (var i = 0; i < entries.length; i++) {
    final e = entries[i];
    if (e.length < 4) continue;
    paths.add(e.substring(3));
    if (e[0] == 'R' || e[0] == 'C') paths.add(entries[++i]); // renamed from
  }
  final tool = RegExp(r'(^|/)\.marionette/');
  paths.removeWhere((p) => p.startsWith(skip) || tool.hasMatch(p));
  final files = [
    for (final p in paths)
      if (FileSystemEntity.isFileSync('$root/$p')) p,
  ];
  final hashes = files.isEmpty
      ? <String>[]
      : LineSplitter.split(
          await _git(root, ['hash-object', '--stdin-paths'], files.join('\n')),
        ).toList();
  return {
    for (final p in paths)
      p: FileSystemEntity.isDirectorySync('$root/$p') ? 'dir' : 'deleted',
    for (var i = 0; i < files.length; i++) files[i]: hashes[i],
  };
}

List<String> _changed(Map<String, String> before, Map<String, String> after) =>
    {...before.keys, ...after.keys}.where((p) => before[p] != after[p]).toList()
      ..sort();

SplayTreeMap<int, Map<String, String>> _snapshots(Directory loop) {
  final snaps = SplayTreeMap<int, Map<String, String>>();
  if (!loop.existsSync()) return snaps;
  for (final f in loop.listSync().whereType<File>()) {
    final m = RegExp(r'snap-(\d+)\.json$').firstMatch(f.path);
    if (m == null) continue;
    final json = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    snaps[int.parse(m[1]!)] = json.cast<String, String>();
  }
  return snaps;
}

/// Task titles from `## <n>. <title>` headings.
Map<int, String> _titles(File tasks) => {
  for (final m in RegExp(
    r'^##\s+(\d+)\.\s+(.+?)\s*$',
    multiLine: true,
  ).allMatches(tasks.readAsStringSync()))
    int.parse(m[1]!): m[2]!,
};

/// [p]'s segments with `.` and `..` resolved, `\` read as `/`.
List<String> _segments(String p) {
  final out = <String>[];
  for (final s in p.replaceAll(r'\', '/').split('/')) {
    if (s == '..' && out.isNotEmpty) {
      out.removeLast();
    } else if (s.isNotEmpty && s != '.') {
      out.add(s);
    }
  }
  return out;
}

/// [path] relative to the repo [root], with `/` separators.
String _relative(String path, String root) {
  final abs = _segments(Directory(path).absolute.path), top = _segments(root);
  bool same(int i) => Platform.isWindows
      ? abs[i].toLowerCase() == top[i].toLowerCase()
      : abs[i] == top[i];
  if (abs.length <= top.length ||
      !List.generate(top.length, same).every((s) => s)) {
    _fail('$path is not a folder inside the git repo $root.');
  }
  return abs.skip(top.length).join('/');
}

Future<String> _git(String dir, List<String> args, [String? input]) async {
  final p = await Process.start('git', args, workingDirectory: dir);
  final out = p.stdout.transform(utf8.decoder).join();
  final err = p.stderr.transform(utf8.decoder).join();
  p.stdin.encoding = utf8;
  if (input != null) p.stdin.write(input);
  await p.stdin.close();
  if (await p.exitCode != 0) _fail('git ${args.first}: ${(await err).trim()}');
  return out;
}

Never _fail(String message) {
  stderr.writeln(message);
  exit(1);
}

String? _opt(List<String> args, String name) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}
