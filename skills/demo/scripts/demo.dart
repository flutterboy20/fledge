// fledge demo: drive a running debug app through a scripted flow with the
// Marionette CLI, screenshot every step, optionally record a video, and build
// PR-ready media with ffmpeg. No model tokens are spent on images.
//
//   fvm dart demo.dart run   <flow.json> [--uri ws://...] [--video] [--no-build]
//   fvm dart demo.dart build <demo dir>
//   fvm dart demo.dart pair  <left.png> <right.png> <out.png> [--labels "Before,After"]
//   fvm dart demo.dart video <in.webm>
//
// Outputs (next to flow.json): shots/NN-slug.png, steps.md, storyboard.gif,
// storyboard.png, and with --video: flow.webm, flow.mp4, flow-preview.gif.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

const _usage = '''
Usage:
  demo.dart run   <flow.json> [--uri ws://...] [--video] [--no-build]
  demo.dart build <demo dir>
  demo.dart pair  <left.png> <right.png> <out.png> [--labels "Before,After"]
  demo.dart video <in.webm>''';

Future<void> main(List<String> args) async {
  if (args.isEmpty) _fail(_usage, code: 64);
  try {
    switch (args.first) {
      case 'run':
        await _run(args.skip(1).toList());
      case 'build':
        if (args.length < 2) _fail(_usage, code: 64);
        await _build(Directory(args[1]));
      case 'pair':
        if (args.length < 4) _fail(_usage, code: 64);
        final labels = (_opt(args, '--labels') ?? 'Before,After').split(',');
        await _pair(
          File(args[1]),
          File(args[2]),
          File(args[3]),
          labels.first.trim(),
          labels.length > 1 ? labels[1].trim() : '',
        );
      case 'video':
        if (args.length < 2) _fail(_usage, code: 64);
        await _convertVideo(File(args[1]));
      default:
        _fail(_usage, code: 64);
    }
  } on _DemoError catch (e) {
    _fail(e.message);
  }
}

// ---------------------------------------------------------------- run

Future<void> _run(List<String> args) async {
  final positional = args.where((a) => !a.startsWith('--')).toList();
  if (positional.isEmpty) _fail(_usage, code: 64);
  final flowFile = File(positional.first);
  if (!flowFile.existsSync())
    throw _DemoError('No flow file: ${flowFile.path}');
  final flow = jsonDecode(flowFile.readAsStringSync()) as Map<String, dynamic>;
  final dir = flowFile.parent;

  final uri = _opt(args, '--uri') ?? flow['uri'] as String?;
  // Marionette 1.0 takes the URI as flutter run prints it (http://...=/) or
  // its ws://.../ws form.
  if (uri == null || !RegExp(r'^(ws|wss|http|https)://').hasMatch(uri)) {
    throw _DemoError(
      'No VM service URI. Pass --uri with the address from "Debug service listening on" in flutter run output (ws://.../ws or http://.../).',
    );
  }
  final pause = (flow['pause'] as num?)?.toDouble() ?? 1.0;
  final video = args.contains('--video') || flow['video'] == true;
  final steps = (flow['steps'] as List).cast<Map<String, dynamic>>();
  final title = flow['title'] as String? ?? 'Demo';

  await _requireTool('ffmpeg', [
    '-version',
  ], 'Install ffmpeg (winget install ffmpeg / brew install ffmpeg).');
  final cli = _Marionette(uri);
  final latency = Stopwatch()..start();
  await cli.check();
  latency.stop();
  final perCall = latency.elapsedMilliseconds / 1000;

  final shotsDir = Directory('${dir.path}/shots');
  if (shotsDir.existsSync()) {
    for (final f in shotsDir.listSync().whereType<File>()) {
      if (RegExp(r'^\d\d-.*\.(png|txt)$').hasMatch(_name(f.path)))
        f.deleteSync();
    }
  }
  shotsDir.createSync(recursive: true);

  _Recorder? recorder;
  if (video) {
    // The CLI stops recording on Ctrl+C or after --duration. Windows can't
    // send Ctrl+C to a child, so record for an estimate built from the
    // measured CLI latency, then trim the video to the real flow length.
    final estimate = steps.fold<double>(3, (t, s) {
      final calls = _commands(s).length + (s['shot'] == false ? 0 : 1);
      return t + pause + calls * (perCall + pause / 2);
    });
    recorder = await _Recorder.start(
      uri,
      File('${dir.path}/flow.webm'),
      math.min((estimate * 1.3).ceil() + 3, 300),
    );
  }

  final log = <String>[];
  var failed = false;
  final watch = Stopwatch()..start();
  for (var i = 0; i < steps.length && !failed; i++) {
    final step = steps[i];
    final caption = step['caption'] as String? ?? 'Step ${i + 1}';
    final n = (i + 1).toString().padLeft(2, '0');
    stdout.writeln('[$n] $caption');
    for (final command in _commands(step)) {
      final result = await cli.run(command);
      log.add(
        '| $n | ${_md(caption)} | `${_md(command.join(' '))}` | ${result.ok ? '✓' : '✗'} ${_md(result.summary)} |',
      );
      if (!result.ok) {
        failed = true;
        stderr.writeln('  ✗ ${command.join(' ')}: ${result.summary}');
        break;
      }
      await _sleep(pause / 2);
    }
    await _sleep(pause);
    if (step['shot'] != false) {
      final shot = '${shotsDir.path}/$n-${_slug(caption)}.png';
      final result = await cli.run(['take-screenshots', '--output', shot]);
      if (result.ok) {
        File('${shotsDir.path}/$n-${_slug(caption)}.txt')
            .writeAsStringSync(caption);
        log.add(
          '| $n | ${_md(caption)} | `take-screenshots` | ✓ shots/$n-${_slug(caption)}.png |',
        );
      } else {
        log.add(
          '| $n | ${_md(caption)} | `take-screenshots` | ✗ ${_md(result.summary)} |',
        );
        failed = true;
      }
    }
  }
  watch.stop();

  final videoSeconds = watch.elapsedMilliseconds / 1000 + pause + 1;
  if (recorder != null) {
    await _sleep(pause);
    await recorder.stop();
  }

  final errors = await cli.run(['get-logs']);
  final exceptions = errors.output
      .split('\n')
      .where(
        (l) => RegExp(
          r'Exception|Error:|overflowed|RenderFlex',
          caseSensitive: false,
        ).hasMatch(l),
      )
      .take(5)
      .toList();

  File('${dir.path}/steps.md').writeAsStringSync(
    [
      '# $title',
      '',
      'Recorded by fledge `demo.dart` from real Marionette CLI results on ${DateTime.now().toIso8601String().substring(0, 16)} (${watch.elapsed.inSeconds}s).',
      '',
      '| # | Step | Command | Result |',
      '|---|---|---|---|',
      ...log,
      '',
      if (exceptions.isEmpty)
        'App logs: no exceptions or overflow errors.'
      else
        'App logs flagged:\n${exceptions.map((e) => '- `${_md(e.trim())}`').join('\n')}',
      '',
    ].join('\n'),
  );

  if (!args.contains('--no-build')) await _build(dir);
  if (recorder != null && recorder.output.existsSync())
    await _convertVideo(recorder.output, maxSeconds: videoSeconds);
  stdout.writeln(
    failed
        ? 'Flow FAILED. See ${dir.path}/steps.md'
        : 'Flow passed: ${steps.length} steps, ${watch.elapsed.inSeconds}s',
  );
  if (failed) exit(1);
}

List<List<String>> _commands(Map<String, dynamic> step) =>
    ((step['do'] as List?) ?? const [])
        .map((c) => (c as List).map((a) => '$a').toList())
        .toList();

class _Result {
  _Result(this.ok, this.output);
  final bool ok;
  final String output;
  String get summary {
    final lines = output
        .trim()
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    return lines.isEmpty ? (ok ? 'ok' : 'failed') : lines.last.trim();
  }
}

class _Marionette {
  _Marionette(this.uri);
  final String uri;

  // Session reports (if the app enables them) would open one directory per
  // CLI call; send them to a temp dir that is deleted at exit.
  late final Directory _sessions = Directory.systemTemp.createTempSync(
    'fledge_demo_sessions',
  );

  Future<void> check() async {
    final r = await run(['get-interactive-elements']);
    if (!r.ok) {
      throw _DemoError(
        'Marionette CLI could not reach the app at $uri: ${r.summary}\n'
        'Is the app running in debug mode, and is marionette_cli active (fvm dart pub global activate marionette_cli)?',
      );
    }
  }

  Future<_Result> run(List<String> command) async {
    try {
      final r = await Process.run(
        'marionette',
        ['--uri', uri, '--timeout', '15', ...command],
        runInShell: Platform.isWindows,
        environment: {'MARIONETTE_SESSION_DIR': _sessions.path},
      );
      return _Result(r.exitCode == 0, '${r.stdout}\n${r.stderr}');
    } on ProcessException catch (e) {
      throw _DemoError(
        'marionette CLI not found (${e.message}). Run: fvm dart pub global activate marionette_cli',
      );
    }
  }
}

class _Recorder {
  _Recorder(this._process, this.output, this._done);
  final Process _process;
  final File output;
  final Future<int> _done;

  static Future<_Recorder> start(String uri, File output, int seconds) async {
    if (output.existsSync()) output.deleteSync();
    final process = await Process.start('marionette', [
      '--uri',
      uri,
      'record-video',
      '--output',
      output.path,
      '--duration',
      '$seconds',
    ], runInShell: Platform.isWindows);
    final started = StringBuffer();
    process.stdout.transform(utf8.decoder).listen(started.write);
    process.stderr.transform(utf8.decoder).listen(stderr.write);
    final done = process.exitCode;
    // Wait for the screencast to start before the first step runs.
    for (var i = 0; i < 40 && !started.toString().contains('Recording'); i++) {
      await _sleep(0.25);
    }
    if (!started.toString().contains('Recording')) {
      stderr.writeln(
        'Video recorder did not report "Recording" yet; continuing.',
      );
    }
    await _sleep(0.5);
    return _Recorder(process, output, done);
  }

  /// Ends the recording: SIGINT where the OS supports it (macOS, Linux),
  /// otherwise waits for --duration to run out. The video is trimmed later.
  Future<void> stop() async {
    if (!Platform.isWindows) _process.kill(ProcessSignal.sigint);
    final code = await _done.timeout(
      const Duration(seconds: 330),
      onTimeout: () {
        _process.kill();
        return -1;
      },
    );
    if (code != 0 || !output.existsSync() || !await _probeOk(output)) {
      stderr.writeln('Video recording failed (exit $code): ${output.path}');
    }
  }
}

// ---------------------------------------------------------------- build

Future<void> _build(Directory dir) async {
  final shotsDir = Directory('${dir.path}/shots');
  final shots = shotsDir.existsSync()
      ? (shotsDir
            .listSync()
            .whereType<File>()
            .where((f) => RegExp(r'^\d\d-.*\.png$').hasMatch(_name(f.path)))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
      : <File>[];
  if (shots.isEmpty)
    throw _DemoError('No step screenshots in ${shotsDir.path}');

  final size = await _imageSize(shots.first);
  // Every cell gets the first shot's aspect ratio, about 360 px on the short side.
  final cell = _fit(size, 360);
  final font = _fontOpt();
  const band = 56;
  final captions = Directory.systemTemp.createTempSync('fledge_captions');
  String caption(File shot, int i) {
    final txt = File(shot.path.replaceAll(RegExp(r'\.png$'), '.txt'));
    final text = txt.existsSync()
        ? txt.readAsStringSync()
        : _name(shot.path)
              .substring(3)
              .replaceAll('.png', '')
              .replaceAll('-', ' ');
    final f = File('${captions.path}/$i.txt')
      ..writeAsStringSync('${i + 1}. ${_wrap(text, (cell.w / 11).floor())}');
    return f.path;
  }

  String frame(int i, String label) =>
      '[$i:v]scale=${cell.w}:${cell.h}:force_original_aspect_ratio=decrease,'
      'pad=${cell.w}:${cell.h}:(ow-iw)/2:(oh-ih)/2:white,'
      'pad=iw+16:ih+$band+16:8:8:0xF2F2F2,'
      "drawtext=${font}textfile='${_esc(label)}':fontsize=18:fontcolor=0x222222:"
      'x=(w-tw)/2:y=h-$band+6:line_spacing=4';

  // Storyboard strip: a grid, at most 4 per row.
  final cols = math.min(shots.length, 4);
  final cw = cell.w + 16, ch = cell.h + band + 16;
  final strip = StringBuffer();
  final inputs = <String>[];
  for (var i = 0; i < shots.length; i++) {
    inputs.addAll(['-i', shots[i].path]);
    strip.write('${frame(i, caption(shots[i], i))}[c$i];');
  }
  final grid = File('${dir.path}/storyboard.png');
  if (shots.length == 1) {
    strip.write('[c0]null[out]');
  } else {
    final layout = [
      for (var i = 0; i < shots.length; i++)
        '${(i % cols) * cw}_${(i ~/ cols) * ch}',
    ].join('|');
    strip.write(
      '${[for (var i = 0; i < shots.length; i++) '[c$i]'].join()}xstack=inputs=${shots.length}:layout=$layout:fill=0xF2F2F2[out]',
    );
  }
  await _ffmpeg([
    ...inputs,
    '-filter_complex',
    strip.toString(),
    '-map',
    '[out]',
    '-frames:v',
    '1',
    '-update',
    '1',
    grid.path,
  ]);

  // Storyboard GIF: one captioned frame per step, 1.6 s each.
  final gifInputs = <String>[];
  final gif = StringBuffer();
  for (var i = 0; i < shots.length; i++) {
    gifInputs.addAll([
      '-loop',
      '1',
      '-t',
      i == shots.length - 1 ? '2.4' : '1.6',
      '-framerate',
      '5',
      '-i',
      shots[i].path,
    ]);
    gif.write('${frame(i, '${captions.path}/$i.txt')},setsar=1[g$i];');
  }
  gif
    ..write(
      '${[for (var i = 0; i < shots.length; i++) '[g$i]'].join()}concat=n=${shots.length}:v=1:a=0,',
    )
    ..write(
      'fps=5,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=none[out]',
    );
  final gifFile = File('${dir.path}/storyboard.gif');
  await _ffmpeg([
    ...gifInputs,
    '-filter_complex',
    gif.toString(),
    '-map',
    '[out]',
    '-loop',
    '0',
    gifFile.path,
  ]);
  captions.deleteSync(recursive: true);

  stdout
    ..writeln('Built ${grid.path} (${_kb(grid)})')
    ..writeln('Built ${gifFile.path} (${_kb(gifFile)})');
  _warnSize(gifFile);
}

// ---------------------------------------------------------------- pair

Future<void> _pair(
  File left,
  File right,
  File out,
  String leftLabel,
  String rightLabel,
) async {
  for (final f in [left, right]) {
    if (!f.existsSync()) throw _DemoError('No image: ${f.path}');
  }
  out.parent.createSync(recursive: true);
  final font = _fontOpt();
  final tmp = Directory.systemTemp.createTempSync('fledge_pair');
  final l = File('${tmp.path}/l.txt')..writeAsStringSync(leftLabel);
  final r = File('${tmp.path}/r.txt')..writeAsStringSync(rightLabel);
  const h = 640;
  String side(int i, File label) =>
      '[$i:v]scale=-2:$h,pad=iw+24:ih+72:12:60:0xF2F2F2,'
      "drawtext=${font}textfile='${_esc(label.path)}':fontsize=26:fontcolor=0x222222:x=(w-tw)/2:y=18";
  await _ffmpeg([
    '-i',
    left.path,
    '-i',
    right.path,
    '-filter_complex',
    '${side(0, l)}[a];${side(1, r)}[b];[a][b]hstack=inputs=2[out]',
    '-map',
    '[out]',
    '-frames:v',
    '1',
    '-update',
    '1',
    out.path,
  ]);
  tmp.deleteSync(recursive: true);
  stdout.writeln('Built ${out.path} (${_kb(out)})');
}

// ---------------------------------------------------------------- video

Future<void> _convertVideo(File webm, {double? maxSeconds}) async {
  if (!webm.existsSync()) throw _DemoError('No video: ${webm.path}');
  final base = webm.path.replaceAll(RegExp(r'\.webm$'), '');
  final mp4 = File('$base.mp4');
  final preview = File('$base-preview.gif');
  final trim = maxSeconds == null
      ? <String>[]
      : ['-t', maxSeconds.toStringAsFixed(1)];
  await _ffmpeg([
    '-i',
    webm.path,
    ...trim,
    '-vf',
    'scale=trunc(iw/2)*2:trunc(ih/2)*2',
    '-c:v',
    'libx264',
    '-pix_fmt',
    'yuv420p',
    '-crf',
    '26',
    '-preset',
    'veryfast',
    '-movflags',
    '+faststart',
    '-an',
    mp4.path,
  ]);
  await _ffmpeg([
    '-i',
    webm.path,
    ...trim,
    '-filter_complex',
    'fps=8,scale=480:-2:flags=lanczos,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=bayer:bayer_scale=4[out]',
    '-map',
    '[out]',
    '-loop',
    '0',
    preview.path,
  ]);
  final secs = await _duration(mp4);
  stdout
    ..writeln('Built ${mp4.path} (${_kb(mp4)}, ${secs.toStringAsFixed(1)}s)')
    ..writeln('Built ${preview.path} (${_kb(preview)})');
  _warnSize(preview);
}

// ---------------------------------------------------------------- helpers

class _DemoError implements Exception {
  _DemoError(this.message);
  final String message;
}

Never _fail(String message, {int code = 1}) {
  stderr.writeln(message);
  exit(code);
}

String? _opt(List<String> args, String name) {
  final i = args.indexOf(name);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}

Future<void> _requireTool(String exe, List<String> args, String hint) async {
  try {
    final r = await Process.run(exe, args);
    if (r.exitCode != 0) throw _DemoError('$exe failed. $hint');
  } on ProcessException {
    throw _DemoError('$exe not found on PATH. $hint');
  }
}

Future<void> _ffmpeg(List<String> args) async {
  final r = await Process.run('ffmpeg', [
    '-hide_banner',
    '-loglevel',
    'error',
    '-y',
    ...args,
  ]);
  if (r.exitCode != 0) throw _DemoError('ffmpeg failed: ${r.stderr}');
}

Future<bool> _probeOk(File f) async {
  try {
    final r = await Process.run('ffprobe', [
      '-v',
      'error',
      '-show_entries',
      'format=duration',
      '-of',
      'csv=p=0',
      f.path,
    ]);
    return r.exitCode == 0 && double.tryParse('${r.stdout}'.trim()) != null;
  } on ProcessException {
    return f.lengthSync() > 1024;
  }
}

Future<double> _duration(File f) async {
  try {
    final r = await Process.run('ffprobe', [
      '-v',
      'error',
      '-show_entries',
      'format=duration',
      '-of',
      'csv=p=0',
      f.path,
    ]);
    return double.tryParse('${r.stdout}'.trim()) ?? 0;
  } on ProcessException {
    return 0;
  }
}

Future<({int w, int h})> _imageSize(File f) async {
  final r = await Process.run('ffprobe', [
    '-v',
    'error',
    '-select_streams',
    'v:0',
    '-show_entries',
    'stream=width,height',
    '-of',
    'csv=p=0:s=x',
    f.path,
  ]);
  final parts = '${r.stdout}'.trim().split('x');
  if (parts.length != 2) return (w: 360, h: 640);
  return (w: int.parse(parts[0]), h: int.parse(parts[1]));
}

({int w, int h}) _fit(({int w, int h}) size, int shortSide) {
  final scale = shortSide / math.min(size.w, size.h);
  int even(double v) => (v / 2).round() * 2;
  return (w: even(size.w * scale), h: even(size.h * scale));
}

/// `fontfile='...':` for drawtext, or empty to use ffmpeg's default font.
String _fontOpt() {
  final font = _font();
  return font == null ? '' : "fontfile='${_esc(font)}':";
}

String? _font() {
  const candidates = [
    'C:/Windows/Fonts/segoeui.ttf',
    'C:/Windows/Fonts/arial.ttf',
    '/System/Library/Fonts/Supplemental/Arial.ttf',
    '/Library/Fonts/Arial.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/TTF/DejaVuSans.ttf',
  ];
  for (final c in candidates) {
    if (File(c).existsSync()) return c;
  }
  return null;
}

/// Escapes a path for use inside a quoted ffmpeg filter option.
String _esc(String path) =>
    path.replaceAll(r'\', '/').replaceAll(':', r'\:').replaceAll("'", r"\'");

String _wrap(String text, int width) {
  final words = text.split(' ');
  final lines = <String>[];
  var line = '';
  for (final w in words) {
    if (line.isNotEmpty && line.length + w.length + 1 > width) {
      lines.add(line);
      line = w;
    } else {
      line = line.isEmpty ? w : '$line $w';
    }
  }
  if (line.isNotEmpty) lines.add(line);
  return lines.take(2).join('\n');
}

String _slug(String s) {
  final slug = s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return slug.isEmpty
      ? 'step'
      : (slug.length > 40 ? slug.substring(0, 40) : slug);
}

String _name(String path) => path.split(RegExp(r'[\\/]')).last;

String _md(String s) => s.replaceAll('|', r'\|').replaceAll('\n', ' ');

String _kb(File f) => '${(f.lengthSync() / 1024).round()} KB';

void _warnSize(File f) {
  if (f.lengthSync() > 10 * 1024 * 1024) {
    stderr.writeln(
      'Warning: ${f.path} is over 10 MB; GitHub will not show it inline. Use fewer steps or a shorter video.',
    );
  }
}

Future<void> _sleep(double seconds) =>
    Future<void>.delayed(Duration(milliseconds: (seconds * 1000).round()));
