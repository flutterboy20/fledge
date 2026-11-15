// Shared git helpers for the fledge hooks.
import 'dart:convert';
import 'dart:io';

Future<String?> git(String root, List<String> args) async {
  final r = await Process.run(
    'git',
    args,
    workingDirectory: root,
    runInShell: true,
    stdoutEncoding: utf8,
  );
  return r.exitCode == 0 ? '${r.stdout}' : null;
}

/// Uncommitted files (modified, staged, untracked), relative to [root],
/// even when the repo root is above it. Null when [root] isn't in a repo.
Future<List<String>?> changedFiles(String root) async {
  final worktree = await git(root, [
    'ls-files',
    '--modified',
    '--others',
    '--exclude-standard',
  ]);
  if (worktree == null) return null;
  final staged =
      await git(root, ['diff', '--name-only', '--cached', '--relative']) ?? '';
  return {
    ...LineSplitter.split(worktree),
    ...LineSplitter.split(staged),
  }.map((p) => p.trim()).where((p) => p.isNotEmpty).toList()..sort();
}

/// Size + mtime of every uncommitted file: changes whenever any of them
/// is edited, created or deleted.
String signatureOf(String root, List<String> files) => files
    .map((p) {
      final f = File('$root/$p');
      return f.existsSync()
          ? '$p:${f.lengthSync()}:${f.lastModifiedSync().millisecondsSinceEpoch}'
          : '$p:deleted';
    })
    .join('\n');

/// Where the hooks remember the working tree between turns (inside .git,
/// so it is never committed or shown in the diff).
Future<File?> stateFile(String root, String name) async {
  final path = await git(root, ['rev-parse', '--git-path', 'fledge/$name']);
  if (path == null) return null;
  final p = path.trim();
  return File(File(p).isAbsolute ? p : '$root/$p');
}

/// Records the current working tree, so the next Stop can tell whether
/// this turn changed files.
Future<void> rememberWorktree(String root) async {
  final files = await changedFiles(root);
  final state = await stateFile(root, 'worktree.txt');
  if (files == null || state == null) return;
  state
    ..createSync(recursive: true)
    ..writeAsStringSync(signatureOf(root, files));
}
