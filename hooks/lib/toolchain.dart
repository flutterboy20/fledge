// Which dart and flutter to run for an app. An app with a `.fvmrc` gets the
// version it pins: straight from the fvm cache when it is installed there
// (no fvm start-up per call), else through `fvm`. An app without one gets
// the dart running this hook and `flutter` from PATH, so fledge works
// without fvm.
import 'dart:convert';
import 'dart:io';

Future<ProcessResult> runDart(String root, List<String> args) =>
    _run(root, dartCommand(root), args);

Future<ProcessResult> runFlutter(String root, List<String> args) =>
    _run(root, flutterCommand(root), args);

List<String> dartCommand(String root) {
  if (!_usesFvm(root)) return [Platform.resolvedExecutable];
  final sdk = _cachedSdk(root);
  final exe =
      '$sdk/bin/cache/dart-sdk/bin/dart${Platform.isWindows ? '.exe' : ''}';
  return sdk != null && File(exe).existsSync() ? [exe] : ['fvm', 'dart'];
}

List<String> flutterCommand(String root) {
  if (!_usesFvm(root)) return ['flutter'];
  final sdk = _cachedSdk(root);
  final exe = '$sdk/bin/flutter${Platform.isWindows ? '.bat' : ''}';
  return sdk != null && File(exe).existsSync() ? [exe] : ['fvm', 'flutter'];
}

bool _usesFvm(String root) => File('$root/.fvmrc').existsSync();

/// The Flutter version in `<root>/.fvmrc`, or null when it can't be read.
String? _pinned(String root) {
  final file = File('$root/.fvmrc');
  try {
    final json = jsonDecode(file.readAsStringSync());
    final version = json is Map ? json['flutter'] : null;
    return version is String && version.isNotEmpty ? version : null;
  } on FormatException {
    return null; // Run through `fvm`, which reports the broken file.
  }
}

/// The pinned SDK folder in the fvm cache, or null when it isn't there.
String? _cachedSdk(String root) {
  final version = _pinned(root);
  if (version == null) return null;
  final env = Platform.environment;
  final home = env['USERPROFILE'] ?? env['HOME'];
  final cache = env['FVM_CACHE_PATH'] ?? (home == null ? null : '$home/fvm');
  if (cache == null) return null;
  final dir = Directory('$cache/versions/$version');
  return dir.existsSync() ? dir.path : null;
}

Future<ProcessResult> _run(String root, List<String> cmd, List<String> args) {
  // A bare name (`fvm`, `flutter`) is found through PATH, and a `.bat` needs
  // cmd on Windows: both go through the shell. A full path to an executable
  // runs directly.
  final shell = !File(cmd.first).isAbsolute || cmd.first.endsWith('.bat');
  return Process.run(
    cmd.first,
    [...cmd.skip(1), ...args],
    workingDirectory: root,
    runInShell: shell,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
}
