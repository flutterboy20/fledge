// The app's stack profile (.claude/fledge.json), written by new-app or
// adapt. It is also fledge's on-switch: the hooks only run when the file
// exists, parses and has "mode": "full" ([guarded]). Without it fledge is in
// skills-only mode. The rule checks read it so they flag what is wrong for
// *this* app's stack, in *its* folders. No file, or a file that doesn't
// parse: fledge's own defaults (Cubit/Bloc, go_router, Dio, get_it) for a
// check run by hand, with [note] saying why.
import 'dart:convert';
import 'dart:io';

/// Whether `.claude/fledge.json` was there and could be read.
enum ProfileFile { missing, unreadable, read }

class Profile {
  const Profile({
    this.file = ProfileFile.read,
    this.mode = 'full',
    this.state = 'bloc',
    this.router = 'go_router',
    this.network = 'dio',
    this.di = 'get_it',
    this.stateDirs = const ['cubit', 'bloc'],
    this.viewDirs = const ['view'],
    this.networkDirs = const ['lib/core/network'],
    this.themeDirs = const ['lib/core/theme'],
    this.debugDirs = const ['lib/core/debug'],
    this.widgetsDirs = const ['lib/core/widgets'],
    this.log = 'appLog',
    this.report = 'reportError',
    this.networkImage = 'AppNetworkImage',
    this.legacy = const {},
    this.checksOff = const {},
    this.note,
  });

  /// Reads `<root>/.claude/fledge.json`; falls back to the defaults.
  factory Profile.load(String root) {
    final file = File('$root/.claude/fledge.json');
    if (!file.existsSync()) {
      return const Profile(
        file: ProfileFile.missing,
        note: 'no .claude/fledge.json, using defaults',
      );
    }
    try {
      final json = jsonDecode(file.readAsStringSync());
      if (json is! Map) throw const FormatException('not a JSON object');
      return Profile.fromJson(json.cast<String, Object?>());
    } on Object catch (e) {
      final why = e is FormatException ? e.message : '$e'.split('\n').first;
      return Profile(
        file: ProfileFile.unreadable,
        note: '.claude/fledge.json unreadable ($why), using defaults',
      );
    }
  }

  factory Profile.fromJson(Map<String, Object?> json) {
    const d = Profile();
    final dirs = _map(json['dirs']);
    final names = _map(json['names']);
    return Profile(
      mode: _string(json['mode']) ?? d.mode,
      state: _string(json['state']) ?? d.state,
      router: _string(json['router']) ?? d.router,
      network: _string(json['network']) ?? d.network,
      di: _string(json['di']) ?? d.di,
      stateDirs: _list(dirs['state']) ?? d.stateDirs,
      viewDirs: _list(dirs['view']) ?? d.viewDirs,
      networkDirs: _list(dirs['network']) ?? d.networkDirs,
      themeDirs: _list(dirs['theme']) ?? d.themeDirs,
      debugDirs: _list(dirs['debug']) ?? d.debugDirs,
      widgetsDirs: _list(dirs['widgets']) ?? d.widgetsDirs,
      log: _string(names['log']) ?? d.log,
      // An explicit null means "the app has none": that check is off.
      report: names.containsKey('report') ? _string(names['report']) : d.report,
      networkImage: names.containsKey('networkImage')
          ? _string(names['networkImage'])
          : d.networkImage,
      legacy: _map(json['legacy']).map((k, v) => MapEntry(k, _string(v) ?? '')),
      checksOff: (_list(json['checksOff']) ?? const []).toSet(),
    );
  }

  final ProfileFile file;

  /// `full`: hooks on. `skills`: the user wants fledge's skills without its
  /// hooks. Anything else is a typo and also keeps the hooks off.
  final String mode;

  final String state;
  final String router;
  final String network;
  final String di;
  final List<String> stateDirs;
  final List<String> viewDirs;
  final List<String> networkDirs;
  final List<String> themeDirs;
  final List<String> debugDirs;
  final List<String> widgetsDirs;
  final String log;
  final String? report;
  final String? networkImage;
  final Map<String, String> legacy;
  final Set<String> checksOff;

  /// Why the defaults are in use, or null when the app's file was read.
  final String? note;

  /// Whether the hooks run for this app: the profile was read and asks for
  /// them. Anything else is skills-only mode, so no hook ever checks an app
  /// against a stack it doesn't use.
  bool get guarded => file == ProfileFile.read && mode == 'full';

  /// Whether normalized [path] (`/lib/a/b.dart`) is inside one of [dirs].
  /// An entry is a folder name (`cubit`), a path (`lib/core/network`), or a
  /// single file (`lib/theme.dart`).
  static bool inAny(String path, List<String> dirs) => dirs.any((d) {
    final entry = d.replaceAll(r'\', '/').replaceAll(RegExp(r'^/+|/+$'), '');
    if (entry.isEmpty) return false;
    return entry.endsWith('.dart')
        ? path.endsWith('/$entry')
        : path.contains('/$entry/');
  });

  static String? _string(Object? v) => v is String && v.isNotEmpty ? v : null;

  static List<String>? _list(Object? v) =>
      v is List ? v.whereType<String>().toList() : null;

  static Map<String, Object?> _map(Object? v) =>
      v is Map ? v.cast<String, Object?>() : const {};
}
