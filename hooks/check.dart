// fledge check: runs the rule checks over a whole project (lib/ and test/),
// or over the files given. Used by doctor, the reviewer, and by hand:
//   fvm dart <fledge>/hooks/check.dart [--strict] [files...]
// Exit 0 when clean, 1 with findings.
import 'dart:io';

import 'lib/checks.dart';

void main(List<String> args) {
  final strict = args.contains('--strict');
  final given = args.where((a) => !a.startsWith('--')).toList();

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
      checkSource(file.path, file.readAsStringSync(), strict: strict),
    );
  }

  if (findings.isEmpty) {
    stdout.writeln('fledge check: no findings');
    exit(0);
  }
  stdout
    ..writeln('fledge check: ${findings.length} finding(s)')
    ..writeln(findings.join('\n'));
  exit(1);
}
