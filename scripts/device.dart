// fledge device: pick the device to run the app on, from what is connected
// now, and boot an emulator when nothing is. Only platforms the app has
// folders for count, so an android+ios app never falls back to Chrome.
//
//   dart device.dart pick  [--want android,web] [--no-boot] [--root <app>]
//   dart device.dart check [--want android,web] [--root <app>]
//
// pick prints one JSON object: {"id", "name", "platform", "kind", "flavor",
// "booted", "notes"}; exit 1 with {"error", "options", "notes"} when nothing
// can run the app. check prints a short report for people and never boots.
//
// Order without --want: phone, running emulator or simulator, browser, boot
// an emulator, desktop. With --want: platform by platform in that order, each
// trying its connected devices first, then booting an emulator for it.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../hooks/lib/toolchain.dart';

const _usage = '''
Usage:
  device.dart pick  [--want android,ios,web] [--no-boot] [--root <app dir>]
  device.dart check [--want android,ios,web] [--root <app dir>]''';

const _platforms = ['android', 'ios', 'web', 'windows', 'macos', 'linux'];
const _kindRank = {'phone': 0, 'emulator': 1, 'browser': 2, 'desktop': 4};
const _bootWait = Duration(minutes: 3);

Future<void> main(List<String> args) async {
  if (args.isEmpty || !{'pick', 'check'}.contains(args.first)) {
    stderr.writeln(_usage);
    exit(64);
  }
  final root = Directory(_opt(args, '--root') ?? '.').absolute.path;
  final want = _opt(args, '--want')
      ?.split(',')
      .map((p) => p.trim().toLowerCase())
      .where((p) => p.isNotEmpty && p != 'any')
      .toList();
  final unknown = want?.where((p) => !_platforms.contains(p)).toList() ?? [];
  if (unknown.isNotEmpty) {
    stderr.writeln(
      'Unknown platform: ${unknown.join(', ')}. '
      'Use ${_platforms.join(', ')} or any.',
    );
    exit(64);
  }

  final scan = await _Scan.run(
    root,
    want,
    noBoot: args.first == 'pick' && args.contains('--no-boot'),
  );
  if (args.first == 'check') {
    stdout.writeln(scan.report());
    exit(scan.choice == null ? 1 : 0);
  }

  final choice = scan.choice;
  if (choice == null) {
    stdout.writeln(
      jsonEncode({
        'error':
            'No device can run this app (${scan.appPlatforms.join(', ')}).',
        'options': scan.options(),
        'notes': scan.notes,
      }),
    );
    exit(1);
  }
  final device = choice is _Boot
      ? await _boot(root, choice, scan)
      : choice as _Device;
  if (device == null) {
    stdout.writeln(
      jsonEncode({
        'error': 'Emulator ${(choice as _Boot).emulator.id} did not come up.',
        'options': scan.options(),
        'notes': scan.notes,
      }),
    );
    exit(1);
  }
  stdout.writeln(
    jsonEncode({
      ...device.toJson(),
      'booted': choice is _Boot,
      'notes': scan.notes,
    }),
  );
}

// ---------------------------------------------------------------- scan

class _Scan {
  _Scan(
    this.appPlatforms,
    this.devices,
    this.emulators,
    this.ignored,
    this.notes,
    this.want,
  );

  final List<String> appPlatforms;
  final List<_Device> devices; // connected, for the app's platforms
  final List<_Emulator> emulators; // not running, for the app's platforms
  final List<_Device> ignored; // connected, but the app can't run there
  final List<String> notes;
  final List<String>? want;

  static Future<_Scan> run(
    String root,
    List<String>? want, {
    bool noBoot = false,
  }) async {
    final app = _appPlatforms(root);
    final notes = <String>[];
    final all = await _devices(root);
    final usable = all.where((d) => app.contains(d.platform)).toList();
    final ignored = all.where((d) => !app.contains(d.platform)).toList();

    // One browser is enough: Chrome first, then Edge; never web-server.
    final browsers = usable.where((d) => d.kind == 'browser').toList()
      ..sort((a, b) => _browserRank(a).compareTo(_browserRank(b)));
    usable.removeWhere((d) => d.kind == 'browser' && d != browsers.firstOrNull);
    usable.removeWhere((d) => d.id == 'web-server');

    final running = usable.where((d) => d.kind == 'emulator').length;
    var emulators = running > 0 && want == null
        ? <_Emulator>[] // A running one wins over booting another.
        : (await _emulators(root))
              .where((e) => app.contains(e.platform))
              .toList();
    if (noBoot && emulators.isNotEmpty) {
      notes.add(
        'Not booting ${emulators.map((e) => e.id).join(', ')} (--no-boot).',
      );
      emulators = [];
    }

    if (app.contains('android')) {
      for (final serial in await _unauthorized()) {
        notes.add(
          'Android phone $serial is connected but not authorised: '
          'unlock it and tap Allow on the USB debugging prompt.',
        );
      }
    }
    if (app.contains('ios') && !Platform.isMacOS) {
      notes.add('iOS needs a Mac: iPhones and simulators are skipped here.');
    }
    final missing = want?.where((p) => !app.contains(p)).toList() ?? [];
    if (missing.isNotEmpty) {
      notes.add(
        'The app has no ${missing.join(', ')} folder: '
        'those platforms are skipped.',
      );
    }
    return _Scan(app, usable, emulators, ignored, notes, want);
  }

  /// The device to use, an emulator to boot, or null.
  Object? get choice {
    if (want != null) {
      for (final p in want!.where(appPlatforms.contains)) {
        final connected = devices.where((d) => d.platform == p).toList()
          ..sort(_byKind);
        if (connected.isNotEmpty) return connected.first;
        final emulator = emulators.where((e) => e.platform == p).firstOrNull;
        if (emulator != null) return _Boot(emulator);
      }
      return null;
    }
    final sorted = [...devices]..sort(_byKind);
    final best = sorted.firstOrNull;
    if (best != null && best.kind != 'desktop') return best;
    // Android emulators first: they boot on every OS.
    final emulator =
        (emulators.toList()..sort(
              (a, b) => (a.platform == 'android' ? 0 : 1).compareTo(
                b.platform == 'android' ? 0 : 1,
              ),
            ))
            .firstOrNull;
    if (emulator != null) return _Boot(emulator);
    return best; // a desktop device, or null
  }

  List<String> options() => [
    if (appPlatforms.contains('android'))
      'Plug in an Android phone with USB debugging on and tap Allow.',
    if (appPlatforms.contains('ios') && Platform.isMacOS)
      'Plug in an iPhone, or open a simulator: open -a Simulator.',
    if ((appPlatforms.contains('android') || appPlatforms.contains('ios')) &&
        emulators.isEmpty)
      'Create an emulator in Android Studio (Device Manager), or '
          'flutter emulators --create --name pixel when a system image is '
          'installed.',
    if (want != null)
      'Use any device for this run instead of ${want!.join(', ')}: --want any.',
    if (!appPlatforms.contains('web'))
      'Add web for quick UI checks: flutter create --platforms web . '
          '(no flavors or Crashlytics on web).',
  ];

  String report() {
    final b = StringBuffer()
      ..writeln(
        'App platforms: ${appPlatforms.isEmpty ? 'none found' : appPlatforms.join(', ')}',
      );
    b.writeln(
      'Connected: ${devices.isEmpty ? 'none for these platforms' : devices.map((d) => '${d.name} (${d.platform} ${d.kind})').join(', ')}',
    );
    if (ignored.isNotEmpty) {
      b.writeln("Can't run this app: ${ignored.map((d) => d.name).join(', ')}");
    }
    if (emulators.isNotEmpty) {
      b.writeln(
        'Emulators to boot: ${emulators.map((e) => '${e.id} (${e.platform})').join(', ')}',
      );
    }
    for (final n in notes) {
      b.writeln('Note: $n');
    }
    final c = choice;
    if (c is _Device) {
      b.write('Result: ok, runs on ${c.name} (-d ${c.id}).');
    } else if (c is _Boot) {
      b.write('Result: ok, boots ${c.emulator.id} when the app runs.');
    } else {
      b.writeln('Result: nothing here can run this app. Options:');
      b.write(options().map((o) => '- $o').join('\n'));
    }
    return b.toString();
  }

  static int _byKind(_Device a, _Device b) =>
      _kindRank[a.kind]!.compareTo(_kindRank[b.kind]!);

  static int _browserRank(_Device d) => switch (d.id) {
    'chrome' => 0,
    'edge' => 1,
    _ => 2,
  };
}

class _Boot {
  _Boot(this.emulator);
  final _Emulator emulator;
}

// ---------------------------------------------------------------- devices

class _Device {
  _Device(this.id, this.name, this.platform, this.kind);
  final String id, name, platform, kind;

  bool get flavor => const {'android', 'ios', 'macos'}.contains(platform);

  Map<String, Object> toJson() => {
    'id': id,
    'name': name,
    'platform': platform,
    'kind': kind,
    'flavor': flavor,
  };
}

class _Emulator {
  _Emulator(this.id, this.platform);
  final String id, platform;
}

List<String> _appPlatforms(String root) =>
    _platforms.where((p) => Directory('$root/$p').existsSync()).toList();

Future<List<_Device>> _devices(String root) async {
  final r = await runFlutter(root, ['devices', '--machine']);
  final out = r.stdout as String;
  final start = out.indexOf('[');
  if (r.exitCode != 0 || start < 0) {
    stderr.writeln('flutter devices failed:\n${r.stderr}$out');
    exit(2);
  }
  final list = jsonDecode(out.substring(start)) as List;
  return [
    for (final d in list.cast<Map<String, dynamic>>())
      if (d['isSupported'] != false)
        if (_platformOf(d['targetPlatform'] as String? ?? '') case final p?)
          _Device(
            d['id'] as String,
            d['name'] as String? ?? d['id'] as String,
            p,
            p == 'web'
                ? 'browser'
                : const {'windows', 'macos', 'linux'}.contains(p)
                ? 'desktop'
                : d['emulator'] == true
                ? 'emulator'
                : 'phone',
          ),
  ];
}

String? _platformOf(String target) {
  if (target.startsWith('android')) return 'android';
  if (target == 'ios') return 'ios';
  if (target.startsWith('web')) return 'web';
  if (target.startsWith('windows')) return 'windows';
  if (target.startsWith('darwin')) return 'macos';
  if (target.startsWith('linux')) return 'linux';
  return null;
}

/// Emulators and simulators that can be booted, from `flutter emulators`.
Future<List<_Emulator>> _emulators(String root) async {
  final r = await runFlutter(root, ['emulators']);
  if (r.exitCode != 0) return [];
  return [
    for (final line in LineSplitter.split(r.stdout as String))
      if (line.split('•').map((s) => s.trim()).toList() case final cols
          when cols.length >= 4 && cols.first != 'Id')
        if (_platformOf(cols.last.toLowerCase()) case final p?)
          _Emulator(cols.first, p),
  ];
}

// ---------------------------------------------------------------- boot

Future<_Device?> _boot(String root, _Boot boot, _Scan scan) async {
  final id = boot.emulator.id;
  final before = scan.devices.map((d) => d.id).toSet();
  stderr.writeln('Booting $id...');
  // `flutter emulators --launch` returns once the emulator process started.
  final launch = await runFlutter(root, ['emulators', '--launch', id]).timeout(
    const Duration(minutes: 1),
    onTimeout: () => ProcessResult(0, 0, '', ''),
  );
  if (launch.exitCode != 0) {
    scan.notes.add('Launching $id failed: ${(launch.stderr as String).trim()}');
    return null;
  }
  final deadline = DateTime.now().add(_bootWait);
  while (DateTime.now().isBefore(deadline)) {
    await Future<void>.delayed(const Duration(seconds: 5));
    final found = (await _devices(root)).where(
      (d) =>
          d.kind == 'emulator' &&
          d.platform == boot.emulator.platform &&
          !before.contains(d.id),
    );
    final device = found.firstOrNull;
    if (device == null) continue;
    if (device.platform == 'android' && !await _androidBooted(device.id)) {
      continue;
    }
    return device;
  }
  scan.notes.add(
    '$id did not finish booting in ${_bootWait.inMinutes} '
    'minutes. Check virtualization (Windows: Hyper-V / WHPX) and try '
    'starting it from Android Studio once.',
  );
  return null;
}

// ---------------------------------------------------------------- adb

/// `adb` from the Android SDK, or null when it can't be found. Flutter
/// finds the SDK itself, so adb is only used for checks Flutter doesn't do.
String? _adb() {
  final env = Platform.environment;
  final exe = Platform.isWindows ? 'adb.exe' : 'adb';
  final home = env['USERPROFILE'] ?? env['HOME'] ?? '';
  for (final sdk in [
    env['ANDROID_HOME'],
    env['ANDROID_SDK_ROOT'],
    if (Platform.isWindows) '${env['LOCALAPPDATA']}/Android/Sdk',
    if (Platform.isMacOS) '$home/Library/Android/sdk',
    if (Platform.isLinux) '$home/Android/Sdk',
  ]) {
    if (sdk == null) continue;
    final f = File('$sdk/platform-tools/$exe');
    if (f.existsSync()) return f.path;
  }
  return null;
}

Future<ProcessResult?> _runAdb(List<String> args) async {
  final adb = _adb();
  if (adb == null) return null;
  try {
    return await Process.run(
      adb,
      args,
      stdoutEncoding: utf8,
    ).timeout(const Duration(seconds: 20));
  } on Object {
    return null;
  }
}

/// Serials `adb devices` lists as unauthorized: plugged in, prompt not
/// accepted. Flutter doesn't list them at all.
Future<List<String>> _unauthorized() async {
  final r = await _runAdb(['devices']);
  if (r == null) return [];
  return [
    for (final line in LineSplitter.split(r.stdout as String))
      if (line.trim().endsWith('unauthorized'))
        line.split(RegExp(r'\s+')).first,
  ];
}

/// An Android emulator shows up in `flutter devices` before it has finished
/// booting; installing then fails. No adb: trust Flutter.
Future<bool> _androidBooted(String serial) async {
  final r = await _runAdb([
    '-s',
    serial,
    'shell',
    'getprop',
    'sys.boot_completed',
  ]);
  return r == null || (r.stdout as String).trim() == '1';
}

String? _opt(List<String> args, String name) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}
