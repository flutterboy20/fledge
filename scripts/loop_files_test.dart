// Tests for loop_files.dart. Each case builds a temp git repo, runs the
// script the way /fledge:loop does, and checks the JSON it prints.
// No packages, like the script:
//
//   dart scripts/loop_files_test.dart
import 'dart:convert';
import 'dart:io';

final _script = File.fromUri(Platform.script.resolve('loop_files.dart')).path;
const _dir = 'docs/features/shop';
var _failed = 0;

Future<void> main() async {
  await _case('new and edited files go to their task', (r) async {
    r.write('lib/cart.dart', 'cart');
    r.write('lib/a.dart', 'a2');
    final snap = await r.run(['snapshot', _dir, '1']);
    _expect(snap['changed'], ['lib/a.dart', 'lib/cart.dart'], 'snapshot 1');
    final plan = await r.run(['commits', _dir]);
    _expect(plan['commits'], [
      _commit('docs(shop): plan feature', ['shop_plan.md', 'shop_tasks.md']),
      {
        'message': 'feat(shop): #1 Cart model',
        'files': ['lib/a.dart', 'lib/cart.dart'],
      },
      _commit('docs(shop): demo and tracker', ['shop_loop.md']),
    ], 'commits');
  });

  await _case('a file changed by two tasks goes to the later one', (r) async {
    r.write('lib/router.dart', 'one');
    r.write('lib/cart.dart', 'cart');
    await r.run(['snapshot', _dir, '1']);
    r.write('lib/router.dart', 'two');
    final snap = await r.run(['snapshot', _dir, '2']);
    _expect(snap['changed'], ['lib/router.dart'], 'snapshot 2');
    final plan = await r.run(['commits', _dir]);
    _expect(_files(plan, '#1'), ['lib/cart.dart'], 'task 1');
    _expect(_files(plan, '#2'), ['lib/router.dart'], 'task 2');
    _expect(plan['shared'], [
      {
        'file': 'lib/router.dart',
        'tasks': [1, 2],
      },
    ], 'shared');
  });

  await _case('files dirty before the loop are excluded or mixed', (r) async {
    r.write('lib/a.dart', 'mine');
    r.write('notes.txt', 'mine');
    await r.run(['snapshot', _dir, '0']); // retake the baseline
    r.write('lib/a.dart', 'mine + task');
    await r.run(['snapshot', _dir, '1']);
    final plan = await r.run(['commits', _dir]);
    _expect(_files(plan, '#1'), ['lib/a.dart'], 'task 1');
    _expect(plan['mixed'], ['lib/a.dart'], 'mixed');
    _expect(plan['excluded'], ['notes.txt'], 'excluded');
  });

  await _case('deleted file and untracked folder', (r) async {
    r.delete('lib/b.dart');
    r.write('lib/cart/data/cart_repo.dart', 'repo');
    r.write('lib/cart/view/cart_page.dart', 'page');
    await r.run(['snapshot', _dir, '1']);
    final plan = await r.run(['commits', _dir]);
    _expect(_files(plan, '#1'), [
      'lib/b.dart',
      'lib/cart/data/cart_repo.dart',
      'lib/cart/view/cart_page.dart',
    ], 'task 1');
  });

  await _case('after the last task; demo; .loop and .marionette', (r) async {
    r.write('lib/cart.dart', 'cart');
    await r.run(['snapshot', _dir, '1']);
    r.write('lib/fix.dart', 'fix');
    r.write('$_dir/demo/storyboard.png', 'png');
    r.write('.marionette/sessions/s.json', '{}');
    final plan = await r.run(['commits', _dir]);
    _expect(_files(plan, 'final verify'), ['lib/fix.dart'], 'final');
    _expect(_files(plan, 'demo and tracker'), [
      '$_dir/demo/storyboard.png',
      '$_dir/shop_loop.md',
    ], 'docs');
    final all = jsonEncode(plan);
    _expect(
      all.contains('.loop') || all.contains('.marionette'),
      false,
      'tools',
    );
  });

  await _case('a later fix to a task file stays with it, listed as late', (
    r,
  ) async {
    r.write('lib/cart.dart', 'cart');
    await r.run(['snapshot', _dir, '1']);
    r.write('lib/cart.dart', 'cart, reviewed');
    r.write('lib/fix.dart', 'fix');
    r.write('$_dir/shop_loop.md', 'state, later');
    final plan = await r.run(['commits', _dir]);
    _expect(_files(plan, '#1'), ['lib/cart.dart'], 'task 1');
    _expect(_files(plan, 'final verify'), ['lib/fix.dart'], 'final');
    _expect(plan['late'], [
      {'file': 'lib/cart.dart', 'task': 1},
    ], 'late');
  });

  await _case('rule files and CLAUDE.md stay out of the commits', (r) async {
    r.write('lib/cart.dart', 'cart');
    await r.run(['snapshot', _dir, '1']);
    r.write('.claude/rules/state.md', 'learned line');
    r.write('CLAUDE.md', 'note');
    final plan = await r.run(['commits', _dir]);
    _expect(_files(plan, 'final verify'), [], 'final');
    _expect(plan['excluded'], [
      '.claude/rules/state.md',
      'CLAUDE.md',
    ], 'excluded');
  });

  await _case('a commit importing a file left uncommitted is in needs', (
    r,
  ) async {
    r.write('pubspec.yaml', 'name: shop\n');
    r.write('lib/core/log.dart', 'void log() {}');
    await r.run(['snapshot', _dir, '0']); // both dirty before the loop
    r.write('lib/cart.dart', '''
import 'package:shop/core/log.dart';
import 'package:other/x.dart';
import 'b.dart';
''');
    r.write('lib/cart/view/page.dart', "import '../../core/log.dart';\n");
    await r.run(['snapshot', _dir, '1']);
    final plan = await r.run(['commits', _dir]);
    _expect(plan['needs'], [
      {
        'file': 'lib/core/log.dart',
        'by': ['lib/cart.dart', 'lib/cart/view/page.dart'],
      },
    ], 'needs');
  });

  await _case('a ticket gets one commit', (r) async {
    const t = 'docs/tickets/cart-total';
    r.write('$t/loop.md', 'state');
    await r.run(['snapshot', t, '0']);
    r.write('lib/a.dart', 'fixed');
    r.write('$t/demo/pairs/before-after.png', 'png');
    await r.run(['snapshot', t, '1']);
    final msg = 'fix(cart): include the first item';
    final plan = await r.run(['commits', t, '--message', msg]);
    _expect(plan['commits'], [
      {
        'message': msg,
        'files': ['$t/demo/pairs/before-after.png', '$t/loop.md', 'lib/a.dart'],
      },
    ], 'commits');
  });

  stdout.writeln(_failed == 0 ? 'All passed.' : '$_failed failed.');
  exit(_failed == 0 ? 0 : 1);
}

/// A repo with a commit, the plan files written (uncommitted, as after
/// planning) and the baseline snapshot taken.
Future<void> _case(String name, Future<void> Function(_Repo r) body) async {
  final r = _Repo(await Directory.systemTemp.createTemp('loop_files_'));
  try {
    for (final args in [
      ['init', '-q'],
      ['config', 'user.email', 'test@example.com'],
      ['config', 'user.name', 'test'],
      ['config', 'core.autocrlf', 'false'],
      ['config', 'commit.gpgsign', 'false'],
    ]) {
      await r.git(args);
    }
    r.write('lib/a.dart', 'a');
    r.write('lib/b.dart', 'b');
    await r.git(['add', '-A']);
    await r.git(['commit', '-qm', 'init']);
    r.write('$_dir/shop_plan.md', 'plan');
    r.write('$_dir/shop_tasks.md', '## 1. Cart model\n\n## 2. Cart screen\n');
    r.write('$_dir/shop_loop.md', 'state');
    await r.run(['snapshot', _dir, '0']);
    await body(r);
    stdout.writeln('ok   $name');
  } on Object catch (e) {
    _failed++;
    stdout.writeln('FAIL $name\n     $e');
  } finally {
    r.dir.deleteSync(recursive: true);
  }
}

Map<String, Object> _commit(String message, List<String> names) => {
  'message': message,
  'files': [for (final n in names) '$_dir/$n'],
};

Object? _files(Map<String, dynamic> plan, String messagePart) => [
  for (final c in plan['commits'] as List)
    if ((c['message'] as String).contains(messagePart)) ...c['files'] as List,
];

void _expect(Object? actual, Object? expected, String what) {
  if (jsonEncode(actual) != jsonEncode(expected)) {
    throw '$what: expected ${jsonEncode(expected)}, got ${jsonEncode(actual)}';
  }
}

class _Repo {
  _Repo(this.dir);
  final Directory dir;

  void write(String path, String text) => File('${dir.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  void delete(String path) => File('${dir.path}/$path').deleteSync();

  Future<void> git(List<String> args) async {
    final r = await Process.run('git', args, workingDirectory: dir.path);
    if (r.exitCode != 0) throw 'git ${args.join(' ')}: ${r.stderr}';
  }

  Future<Map<String, dynamic>> run(List<String> args) async {
    final r = await Process.run(
      Platform.resolvedExecutable,
      [_script, ...args],
      workingDirectory: dir.path,
      stdoutEncoding: utf8,
    );
    if (r.exitCode != 0) throw 'loop_files ${args.join(' ')}: ${r.stderr}';
    return jsonDecode(r.stdout as String) as Map<String, dynamic>;
  }
}
