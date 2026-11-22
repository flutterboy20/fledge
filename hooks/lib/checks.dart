// fledge rule checks: fast text checks for project rules that a linter
// doesn't cover. Used by the post-edit hook (one file) and by check.dart
// (whole project). Silence a finding with `// fledge:allow` on that line or
// the line above.

class Finding {
  Finding(this.path, this.line, this.message);

  final String path;
  final int line;
  final String message;

  @override
  String toString() => '$path:$line - $message';
}

class _Rule {
  const _Rule(this.pattern, this.message, {this.appliesTo, this.code = false});

  final RegExp pattern;
  final String message;

  /// Normalized path ('/' separators) -> whether the rule applies.
  final bool Function(String path)? appliesTo;

  /// Match code only: string literals are blanked first, so `'Saved!'`
  /// doesn't look like a null check.
  final bool code;
}

bool _notIn(String path, List<String> parts) =>
    !parts.any((p) => path.contains(p));

/// UI and state code: a crash here isn't behind `guard()` or a repository
/// try/catch, so it breaks the screen.
bool _uiOrState(String p) =>
    p.contains('/lib/') &&
    (p.contains('/view/') || p.contains('/cubit/') || p.contains('/bloc/'));

final _stringLiteral = RegExp(r'''r?'(?:[^'\\]|\\.)*'|r?"(?:[^"\\]|\\.)*"''');

String _stripStrings(String line) => line.replaceAll(_stringLiteral, "''");

final _rules = <_Rule>[
  _Rule(
    RegExp(r'(?<![\w.])print\('),
    'print() - use appLog() (rules/errors.md)',
    appliesTo: (p) => p.contains('/lib/'),
  ),
  _Rule(
    RegExp(r'\bdeveloper\.log\('),
    'developer.log() - use appLog() (rules/errors.md)',
    appliesTo: (p) => _notIn(p, ['/core/debug/']),
  ),
  _Rule(
    RegExp(r'catch\s*\([^)]*\)\s*\{\s*\}'),
    'empty catch - log it, and reportError() if unexpected (rules/errors.md)',
  ),
  _Rule(
    RegExp(r'catch\s*\(\s*\w+\s*\)'),
    'catch without the stack trace - use catch (e, s) (rules/errors.md)',
    appliesTo: (p) => p.contains('/lib/'),
  ),
  _Rule(
    RegExp(r'context\s*\.\s*(watch|select)\s*[<(]'),
    'context.watch/select - wrap the subtree in BlocSelector/BlocBuilder '
    'instead (rules/architecture.md)',
    appliesTo: (p) => p.contains('/lib/'),
  ),
  _Rule(
    RegExp(r'=\s*context\.read<[^>]+>\(\)\.state'),
    'state read into a local - wrap the subtree in BlocSelector/BlocBuilder '
    '(rules/architecture.md)',
    appliesTo: (p) => p.contains('/lib/'),
  ),
  _Rule(
    RegExp(r'(?<![\w.])Dio\('),
    'Dio() outside core/network - get it from get_it (rules/network.md)',
    appliesTo: (p) => p.contains('/lib/') && _notIn(p, ['/core/network/']),
  ),
  _Rule(
    RegExp(r'\bColor\(0x'),
    'hardcoded color - use Theme.of(context) (rules/architecture.md)',
    appliesTo: (p) => p.contains('/lib/') && _notIn(p, ['/core/theme/']),
  ),
  _Rule(
    RegExp(r'\b(GetIt|getIt)\b'),
    'GetIt inside a cubit/bloc - pass dependencies in the constructor '
    '(rules/state.md)',
    appliesTo: (p) => p.contains('/cubit/') || p.contains('/bloc/'),
  ),
  _Rule(
    RegExp(r'\b(FirebaseCrashlytics|Sentry|DatadogSdk)\.'),
    'crash SDK called directly - use reportError() (rules/errors.md)',
    appliesTo: (p) =>
        p.contains('/lib/') &&
        _notIn(p, ['/core/debug/', '/bootstrap.dart', '/main_']),
  ),
  // Things that break a screen at runtime (rules/errors.md "Nothing breaks
  // the screen").
  _Rule(
    RegExp(r'(?<=[\w)\]])!(?!=)'),
    '`!` null check in UI/state code - handle null (`?.`, `??`, '
    '`if (x case final v?)`), or move it behind a try/catch in the '
    'repository (rules/errors.md)',
    appliesTo: _uiOrState,
    code: true,
  ),
  _Rule(
    RegExp(r'\bas\s+[A-Z]\w*(?:<[^;]*?>)?(?![?\w<>])'),
    'hard `as` cast in UI/state code - use a pattern (`if (x case Foo f)`) '
    'or `as Foo?`, or cast in the repository behind a try/catch '
    '(rules/errors.md)',
    appliesTo: _uiOrState,
    code: true,
  ),
  _Rule(
    RegExp(r'(?<![\w.])(Image\.network|CachedNetworkImage)\('),
    'network image without a fallback - use AppNetworkImage '
    '(core/widgets/app_network_image.dart, rules/errors.md)',
    appliesTo: (p) => p.contains('/lib/') && _notIn(p, ['/core/widgets/']),
  ),
  // Weakened tests: green by lowering the bar instead of fixing the code.
  _Rule(
    RegExp(
      r'\bskip:\s*(true|['
      "'"
      r'"])',
    ),
    'skipped test - fix the code or ask; never skip to get green '
    '(rules/testing.md)',
    appliesTo: (p) => p.contains('/test/') || p.contains('/integration_test/'),
  ),
  _Rule(
    RegExp(r'@Skip\('),
    'skipped test file - fix the code or ask (rules/testing.md)',
    appliesTo: (p) => p.contains('/test/') || p.contains('/integration_test/'),
  ),
  _Rule(
    RegExp(r',\s*anything\s*\)'),
    'expect(..., anything) asserts nothing - check the real value '
    '(rules/testing.md)',
    appliesTo: (p) => p.contains('/test/') || p.contains('/integration_test/'),
  ),
];

/// `// ignore:` / `// ignore_for_file:` must have a reason on the comment
/// line right above it, so silenced lints are deliberate and reviewable.
final _ignoreDirective = RegExp(r'^//\s*ignore(_for_file)?\s*:');
final _inlineIgnore = RegExp(r'//\s*ignore(_for_file)?\s*:');
const _ignoreMessage =
    'lint silenced without a reason - fix it, or put the ignore on its own '
    'line with a one-line reason comment right above it';

final _debugLeftover = _Rule(
  RegExp(r'\[DEBUG'),
  'leftover [DEBUG line - remove it (debug skill)',
);

bool isCheckable(String path) {
  final p = path.replaceAll(r'\', '/');
  return p.endsWith('.dart') &&
      !p.endsWith('.g.dart') &&
      !p.endsWith('.freezed.dart') &&
      !p.contains('/l10n/gen/') &&
      !p.contains('/.dart_tool/');
}

/// Checks one file's [source]. [strict] adds checks that are fine mid-task
/// but not at review time (leftover `[DEBUG` lines).
List<Finding> checkSource(String path, String source, {bool strict = false}) {
  final norm = '/${path.replaceAll(r'\', '/')}';
  final rules = [
    ..._rules,
    if (strict) _debugLeftover,
  ].where((r) => r.appliesTo?.call(norm) ?? true).toList();
  final lines = source.split('\n');
  final findings = <Finding>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final trimmed = line.trimLeft();
    if (_ignoreDirective.hasMatch(trimmed)) {
      final above = i > 0 ? lines[i - 1].trimLeft() : '';
      final hasReason =
          above.startsWith('//') &&
          !_ignoreDirective.hasMatch(above) &&
          above.substring(2).trim().isNotEmpty;
      if (!hasReason) findings.add(Finding(path, i + 1, _ignoreMessage));
      continue;
    }
    if (!trimmed.startsWith('//') && _inlineIgnore.hasMatch(line)) {
      findings.add(Finding(path, i + 1, _ignoreMessage));
    }
    if (rules.isEmpty) continue;
    if (trimmed.startsWith('//') || trimmed.startsWith('*')) continue;
    if (line.contains('fledge:allow') ||
        (i > 0 &&
            lines[i - 1].trimLeft().startsWith('//') &&
            lines[i - 1].contains('fledge:allow'))) {
      continue;
    }
    final code = _stripStrings(line);
    for (final rule in rules) {
      if (rule.pattern.hasMatch(rule.code ? code : line)) {
        findings.add(Finding(path, i + 1, rule.message));
      }
    }
  }
  return findings;
}
