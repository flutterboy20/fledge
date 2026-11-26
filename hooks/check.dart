// fledge check: runs the rule checks over a whole project (lib/ and test/),
// or over the files given, for the app's stack profile (.claude/fledge.json).
// Used by doctor, adapt, the reviewer, and by hand. Run it in the app root
// (`fvm dart` when the app has a .fvmrc, else `dart`):
//   dart <fledge>/hooks/check.dart [--strict] [--summary] [files...]
//   dart <fledge>/hooks/check.dart --list
// Unlike the hooks, it also runs without a profile (fledge's defaults).
// --summary: counts per check id instead of every finding.
// --list: every check id, whether it is on for this app, and what it flags.
// Exit 0 when clean, 1 with findings.
import 'dart:io';

import 'lib/checks.dart';

void main(List<String> args) {
  final strict = args.contains('--strict');
  final summary = args.contains('--summary');
  final given = args.where((a) => !a.startsWith('--')).toList();

  final root =
      Platform.environment['CLAUDE_PROJECT_DIR'] ?? Directory.current.path;
  final profile = Profile.load(
    File('${Directory.current.path}/.claude/fledge.json').existsSync()
        ? Directory.current.path
        : root,
  );
  if (profile.note != null) stdout.writeln('fledge check: ${profile.note}');

  if (args.contains('--list')) {
    _list(profile);
    exit(0);
  }

  final files = given.isNotEmpty
      ? given.map(File.new).toList()
      : ['lib', 'test']
            .map(Directory.new)
            .where((d) => d.existsSync())
            .expand((d) => d.listSync(recursive: true))
            .whereType<File>()
            .toList();

  final findings = <Finding>[];
  for (final file in files) {
    if (!isCheckable(file.path) || !file.existsSync()) continue;
    findings.addAll(
      checkSource(
        file.path,
        file.readAsStringSync(),
        strict: strict,
        profile: profile,
      ),
    );
  }

  if (findings.isEmpty) {
    stdout.writeln('fledge check: no findings');
    exit(0);
  }
  stdout.writeln('fledge check: ${findings.length} finding(s)');
  if (summary) {
    final counts = <String, int>{};
    for (final f in findings) {
      counts[f.id] = (counts[f.id] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final e in sorted) {
      stdout.writeln('${e.value.toString().padLeft(5)}  ${e.key}');
    }
  } else {
    stdout.writeln(findings.join('\n'));
  }
  exit(1);
}

void _list(Profile profile) {
  stdout.writeln(
    'stack: state=${profile.state} router=${profile.router} '
    'network=${profile.network} di=${profile.di}',
  );
  for (final rule in [...rules, debugLeftover]) {
    final on = rule.isOn(profile) ? 'on ' : 'off';
    stdout.writeln('$on  ${rule.id.padRight(24)} ${rule.about}');
  }
  final ignoreOn = profile.checksOff.contains(ignoreId) ? 'off' : 'on ';
  stdout.writeln(
    '$ignoreOn  ${ignoreId.padRight(24)} // ignore without a reason comment',
  );
}
