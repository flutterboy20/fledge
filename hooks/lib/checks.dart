// fledge rule checks: fast text checks for project rules that a linter
// doesn't cover. Used by the post-edit hook (one file) and by check.dart
// (whole project). Which checks run, in which folders and with which names,
// comes from the app's stack profile (profile.dart). Silence a finding with
// `// fledge:allow` on that line or the line above; turn a check off for the
// whole app by adding its id to `checksOff` in .claude/fledge.json.
import 'profile.dart';

export 'profile.dart';

class Finding {
  Finding(this.path, this.line, this.id, this.message);

  final String path;
  final int line;
  final String id;
  final String message;

  @override
  String toString() => '$path:$line - $message [$id]';
}

class Rule {
  const Rule(
    this.id,
    this.pattern,
    this.message, {
    this.about = '',
    this.enabled,
    this.appliesTo,
    this.code = false,
    this.inCallback = false,
  });

  final String id;
  final RegExp pattern;
  final String Function(Profile p) message;

  /// One line for `check.dart --list`.
  final String about;

  /// Whether the check fits this app's stack at all.
  final bool Function(Profile p)? enabled;

  /// Normalized path ('/' separators, leading '/') -> whether it applies.
  final bool Function(String path, Profile p)? appliesTo;

  /// Match code only: string literals are blanked first, so `'Saved!'`
  /// doesn't look like a null check.
  final bool code;

  /// Match only inside a callback argument (`onPressed: () { ... }`), over
  /// all its lines: formatted code puts the body below the `onX:` line.
  final bool inCallback;

  bool isOn(Profile p) =>
      !p.checksOff.contains(id) && (enabled?.call(p) ?? true);
}

bool _inLib(String p) => p.contains('/lib/');

bool _inTests(String p) =>
    p.contains('/test/') || p.contains('/integration_test/');

/// UI and state code: a crash here isn't behind the network layer or a
/// repository try/catch, so it breaks the screen.
bool _uiOrState(String p, Profile profile) =>
    _inLib(p) &&
    (Profile.inAny(p, profile.viewDirs) || Profile.inAny(p, profile.stateDirs));

/// Start of a callback argument: `onPressed: () => ...`, `onTap: () {`,
/// `onChanged: (v) async {`.
final _callbackStart = RegExp(
  r'\bon[A-Z]\w*\s*:\s*\([^)]*\)\s*(?:async\s*)?(?:=>|\{)',
);

int _indent(String line) => line.length - line.trimLeft().length;

/// The callback body that follows [start] on the same line, and whether it
/// also ends on this line (`onPressed: () => go(), child: ...` ends at the
/// top-level comma; `onTap: () { go(); },` at the closing brace).
({String body, bool ends}) _callbackBody(String line, int start) {
  var depth = 0;
  for (var i = start; i < line.length; i++) {
    final c = line[i];
    if ('([{'.contains(c)) depth++;
    if (')]}'.contains(c)) depth--;
    if (depth < 0 || (depth == 0 && c == ',')) {
      return (body: line.substring(start, i), ends: true);
    }
  }
  return (body: line.substring(start), ends: false);
}

final _stringLiteral = RegExp(r'''r?'(?:[^'\\]|\\.)*'|r?"(?:[^"\\]|\\.)*"''');

String _stripStrings(String line) => line.replaceAll(_stringLiteral, "''");

final rules = <Rule>[
  Rule(
    'print',
    RegExp(r'(?<![\w.])print\('),
    (p) => 'print() - use ${p.log}() (rules/errors.md)',
    about: 'print() in app code',
    appliesTo: (path, _) => _inLib(path),
  ),
  Rule(
    'developer-log',
    RegExp(r'\bdeveloper\.log\('),
    (p) => 'developer.log() - use ${p.log}() (rules/errors.md)',
    about: 'developer.log() outside the debug folder',
    appliesTo: (path, p) => !Profile.inAny(path, p.debugDirs),
  ),
  Rule(
    'empty-catch',
    RegExp(r'catch\s*\([^)]*\)\s*\{\s*\}'),
    (p) =>
        'empty catch - log it${p.report == null ? '' : ', and ${p.report}() '
                  'if unexpected'} (rules/errors.md)',
    about: 'catch block with nothing in it',
  ),
  Rule(
    'catch-no-stack',
    RegExp(r'catch\s*\(\s*\w+\s*\)'),
    (_) => 'catch without the stack trace - use catch (e, s) (rules/errors.md)',
    about: 'catch (e) without the stack trace',
    appliesTo: (path, _) => _inLib(path),
  ),
  // State: Bloc / Cubit.
  Rule(
    'state-watch-in-build',
    RegExp(r'context\s*\.\s*(watch|select)\s*[<(]'),
    (_) =>
        'context.watch/select - wrap the subtree in BlocSelector/BlocBuilder '
        'instead (rules/state.md)',
    about: 'bloc: context.watch/select instead of a bloc widget',
    // Provider code (even legacy) uses context.watch on purpose.
    enabled: (p) => p.state == 'bloc' && p.legacy['state'] != 'provider',
    appliesTo: (path, _) => _inLib(path),
  ),
  Rule(
    'state-read-local',
    RegExp(r'=\s*context\.read<[^>]+>\(\)\.state'),
    (_) =>
        'state read into a local - wrap the subtree in BlocSelector/'
        'BlocBuilder (rules/state.md)',
    about: 'bloc: context.read<X>().state assigned to a local',
    enabled: (p) => p.state == 'bloc',
    appliesTo: (path, _) => _inLib(path),
  ),
  // State: any library that listens through context or ref.
  Rule(
    'watch-in-callback',
    RegExp(r'\b(?:context|ref)\s*\.\s*watch\s*[<(]'),
    inCallback: true,
    (_) =>
        'watch inside a callback - use read for calls; watch only while '
        'building (rules/state.md)',
    about: 'provider/riverpod: context.watch or ref.watch in onX:',
    // Bloc apps: state-watch-in-build already flags every context.watch.
    enabled: (p) =>
        const {'provider', 'riverpod'}.contains(p.state) ||
        const {'provider', 'riverpod'}.contains(p.legacy['state']),
    appliesTo: (path, _) => _inLib(path),
  ),
  Rule(
    'provider-of-in-callback',
    RegExp(r'\bProvider\.of<[^>]+>\(\s*context\s*\)'),
    inCallback: true,
    (_) =>
        'Provider.of(context) in a callback listens and throws - use '
        'context.read (rules/state.md)',
    about: 'provider: Provider.of(context) without listen: false in onX:',
    enabled: (p) => p.state == 'provider' || p.legacy['state'] == 'provider',
    appliesTo: (path, _) => _inLib(path),
  ),
  Rule(
    'getx-put-in-view',
    RegExp(r'\bGet\.put\s*[<(]'),
    (_) =>
        'Get.put in a widget - register it in the route Bindings '
        '(rules/state.md)',
    about: 'getx: Get.put inside view folders',
    enabled: (p) => p.state == 'getx',
    appliesTo: (path, p) => _inLib(path) && Profile.inAny(path, p.viewDirs),
  ),
  Rule(
    'locator-in-state',
    RegExp(r'\b(GetIt|getIt)\b'),
    (_) =>
        'GetIt inside a state holder - pass dependencies in the constructor '
        '(rules/state.md)',
    about: 'get_it: service locator called inside state folders',
    enabled: (p) => p.di == 'get_it',
    appliesTo: (path, p) => Profile.inAny(path, p.stateDirs),
  ),
  // Network.
  Rule(
    'dio-outside-core',
    RegExp(r'(?<![\w.])Dio\('),
    (_) =>
        'Dio() outside the network folder - get it from DI (rules/network.md)',
    about: 'dio: Dio() created outside the network folder',
    enabled: (p) => p.network == 'dio',
    appliesTo: (path, p) => _inLib(path) && !Profile.inAny(path, p.networkDirs),
  ),
  Rule(
    'http-direct',
    RegExp(r'(?<![\w.])http\.(get|post|put|patch|delete|head|read)\('),
    (_) =>
        'top-level http call outside the network folder - go through the API '
        'client (rules/network.md)',
    about: 'http: http.get/post/... outside the network folder',
    enabled: (p) => p.network == 'http',
    appliesTo: (path, p) => _inLib(path) && !Profile.inAny(path, p.networkDirs),
  ),
  // UI.
  Rule(
    'hard-color',
    RegExp(r'\bColor\(0x'),
    (_) => 'hardcoded color - use Theme.of(context) (rules/architecture.md)',
    about: 'Color(0x...) outside the theme folder',
    appliesTo: (path, p) => _inLib(path) && !Profile.inAny(path, p.themeDirs),
  ),
  Rule(
    'crash-sdk-direct',
    RegExp(r'\b(FirebaseCrashlytics|Sentry|DatadogSdk)\.'),
    (p) => 'crash SDK called directly - use ${p.report}() (rules/errors.md)',
    about: 'crash SDK called outside the debug folder and main files',
    enabled: (p) => p.report != null,
    appliesTo: (path, p) =>
        _inLib(path) &&
        !Profile.inAny(path, p.debugDirs) &&
        !path.endsWith('/bootstrap.dart') &&
        !RegExp(r'/main(_\w+)?\.dart$').hasMatch(path),
  ),
  // Things that break a screen at runtime (rules/errors.md "Nothing breaks
  // the screen").
  Rule(
    'null-bang',
    RegExp(r'(?<=[\w)\]])!(?!=)'),
    (_) =>
        '`!` null check in UI/state code - handle null (`?.`, `??`, '
        '`if (x case final v?)`), or move it behind a try/catch in the '
        'repository (rules/errors.md)',
    about: '`!` in view and state folders',
    appliesTo: _uiOrState,
    code: true,
  ),
  Rule(
    'hard-cast',
    RegExp(r'\bas\s+[A-Z]\w*(?:<[^;]*?>)?(?![?\w<>])'),
    (_) =>
        'hard `as` cast in UI/state code - use a pattern (`if (x case Foo f)`) '
        'or `as Foo?`, or cast in the repository behind a try/catch '
        '(rules/errors.md)',
    about: 'hard `as Foo` in view and state folders',
    appliesTo: _uiOrState,
    code: true,
  ),
  Rule(
    'raw-network-image',
    RegExp(r'(?<![\w.])(Image\.network|CachedNetworkImage)\('),
    (p) =>
        'network image without a fallback - use ${p.networkImage} '
        '(rules/errors.md)',
    about: 'Image.network/CachedNetworkImage outside shared widgets',
    enabled: (p) => p.networkImage != null,
    appliesTo: (path, p) => _inLib(path) && !Profile.inAny(path, p.widgetsDirs),
  ),
  // Weakened tests: green by lowering the bar instead of fixing the code.
  Rule(
    'skip-test',
    RegExp(
      r'\bskip:\s*(true|['
      "'"
      r'"])',
    ),
    (_) =>
        'skipped test - fix the code or ask; never skip to get green '
        '(rules/testing.md)',
    about: 'skip: in a test',
    appliesTo: (path, _) => _inTests(path),
  ),
  Rule(
    'skip-file',
    RegExp(r'@Skip\('),
    (_) => 'skipped test file - fix the code or ask (rules/testing.md)',
    about: '@Skip on a test file',
    appliesTo: (path, _) => _inTests(path),
  ),
  Rule(
    'anything-matcher',
    RegExp(r',\s*anything\s*\)'),
    (_) =>
        'expect(..., anything) asserts nothing - check the real value '
        '(rules/testing.md)',
    about: 'expect(x, anything)',
    appliesTo: (path, _) => _inTests(path),
  ),
];

/// `// ignore:` / `// ignore_for_file:` must have a reason on the comment
/// line right above it, so silenced lints are deliberate and reviewable.
const ignoreId = 'ignore-no-reason';
final _ignoreDirective = RegExp(r'^//\s*ignore(_for_file)?\s*:');
final _inlineIgnore = RegExp(r'//\s*ignore(_for_file)?\s*:');
const _ignoreMessage =
    'lint silenced without a reason - fix it, or put the ignore on its own '
    'line with a one-line reason comment right above it';

final debugLeftover = Rule(
  'debug-leftover',
  RegExp(r'\[DEBUG'),
  (_) => 'leftover [DEBUG line - remove it (debug skill)',
  about: 'leftover [DEBUG lines (strict only)',
);

bool isCheckable(String path) {
  final p = path.replaceAll(r'\', '/');
  return p.endsWith('.dart') &&
      !p.endsWith('.g.dart') &&
      !p.endsWith('.freezed.dart') &&
      !p.endsWith('.gr.dart') &&
      !p.endsWith('.config.dart') &&
      !p.contains('/l10n/gen/') &&
      !p.contains('/.dart_tool/');
}

/// Checks one file's [source] for this app's [profile]. [strict] adds checks
/// that are fine mid-task but not at review time (leftover `[DEBUG` lines).
List<Finding> checkSource(
  String path,
  String source, {
  bool strict = false,
  Profile profile = const Profile(),
}) {
  final norm = '/${path.replaceAll(r'\', '/')}';
  final active = [
    ...rules,
    if (strict) debugLeftover,
  ].where((r) => r.isOn(profile)).toList();
  final applying = active
      .where((r) => r.appliesTo?.call(norm, profile) ?? true)
      .toList();
  final checkIgnores = !profile.checksOff.contains(ignoreId);
  final lines = source.split('\n');
  final findings = <Finding>[];
  // Indents of the `onX:` lines whose callback body we are inside. Formatted
  // Dart indents a body deeper than its `onX:` line, and the closing `}` / `)`
  // comes back to that indent.
  final callbacks = <int>[];
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final trimmed = line.trimLeft();
    if (trimmed.isNotEmpty) {
      final indent = _indent(line);
      while (callbacks.isNotEmpty && indent <= callbacks.last) {
        callbacks.removeLast();
      }
    }
    final start = _callbackStart.firstMatch(line);
    final sameLine = start == null ? null : _callbackBody(line, start.end);
    // The part of this line that is inside a callback, or null.
    final callbackText = sameLine != null
        ? sameLine.body
        : callbacks.isNotEmpty
        ? line
        : null;
    // A body that continues on the next lines: track it until the indent
    // comes back.
    if (sameLine != null && !sameLine.ends) callbacks.add(_indent(line));
    if (_ignoreDirective.hasMatch(trimmed)) {
      final above = i > 0 ? lines[i - 1].trimLeft() : '';
      final hasReason =
          above.startsWith('//') &&
          !_ignoreDirective.hasMatch(above) &&
          above.substring(2).trim().isNotEmpty;
      if (!hasReason && checkIgnores) {
        findings.add(Finding(path, i + 1, ignoreId, _ignoreMessage));
      }
      continue;
    }
    if (checkIgnores &&
        !trimmed.startsWith('//') &&
        _inlineIgnore.hasMatch(line)) {
      findings.add(Finding(path, i + 1, ignoreId, _ignoreMessage));
    }
    if (applying.isEmpty) continue;
    if (trimmed.startsWith('//') || trimmed.startsWith('*')) continue;
    if (line.contains('fledge:allow') ||
        (i > 0 &&
            lines[i - 1].trimLeft().startsWith('//') &&
            lines[i - 1].contains('fledge:allow'))) {
      continue;
    }
    final code = _stripStrings(line);
    for (final rule in applying) {
      final text = rule.inCallback
          ? callbackText
          : rule.code
          ? code
          : line;
      if (text != null && rule.pattern.hasMatch(text)) {
        findings.add(Finding(path, i + 1, rule.id, rule.message(profile)));
      }
    }
  }
  return findings;
}
