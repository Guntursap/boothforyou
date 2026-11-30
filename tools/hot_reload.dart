// Hot reload for the app the user already runs, then capture from it.
//
// `flutter attach --machine` is the only client that can ask the running
// app to reload: a second DDS client's `reloadSources` is rejected with
// "Error while starting Kernel isolate task" because the kernel-service
// listener belongs to the `flutter run` process that started the app.
// When the app's debugger is already held by `flutter run` (Android
// allows one), the attach never completes the debugger handshake and this
// tool exits 3, telling the user to press `r` in their own shell.
//
//   dart run tools/hot_reload.dart check     # appId/deviceId/supportsRestart
//   dart run tools/hot_reload.dart reload    # hot reload
//   dart run tools/hot_reload.dart restart   # hot restart (fullRestart)
//
// Exit codes: 0 reloaded, 1 attach timeout (app not running), 3 reload
// unavailable over a second client.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const serial = '3810b0e';
const pidFile = 'preview/.attach_pid';
const logFile = 'preview/.attach.log';
const unavailable =
    'reload unavailable over a second client — press r in your flutter run';

Future<void> main(List<String> args) async {
  final cmd = args.isEmpty ? 'check' : args.first;
  if (cmd != 'check' && cmd != 'reload' && cmd != 'restart') {
    stderr.writeln('usage: hot_reload.dart check|reload|restart');
    exit(2);
  }
  exitCode = await _run(cmd);
  exit(exitCode);
}

Future<int> _run(String cmd) async {
  Directory('preview').createSync(recursive: true);
  _killStaleAttach();
  final log = File(logFile).openWrite(mode: FileMode.append);
  final frames = _Frames();
  final process = await Process.start('flutter', [
    'attach',
    '-d',
    serial,
    '--machine',
  ]);
  File(pidFile).writeAsStringSync('${process.pid}');
  process.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter())
      .listen((line) {
        log.writeln(line);
        if (line.contains('IsolateReload') || line.contains('IsolateStart')) {
          frames.isolateEvent = true;
        }
        if (line.contains('Unable to connect') ||
            line.contains('Lost connection')) {
          frames.lost = true;
        }
        final trimmed = line.trim();
        if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
          try {
            final decoded = jsonDecode(trimmed);
            // `--machine` frames arrive both bare and as one-element arrays.
            final list = decoded is List ? decoded : [decoded];
            var added = false;
            for (final frame in list) {
              if (frame is Map<String, dynamic>) {
                frames.add(frame);
                added = true;
              }
            }
            if (added) return;
          } catch (_) {
            // Not a protocol frame: keep it in the log only.
          }
        }
        frames.raw(trimmed);
      });
  process.stderr
      .transform(const Utf8Decoder(allowMalformed: true))
      .listen(log.writeln);
  try {
    return await _drive(cmd, frames, process);
  } finally {
    // Kill the attach's children (`adb logcat`) before the attach itself:
    // a timed-out attach never runs its own cleanup and left logcat
    // processes behind on this device.
    for (final pid in await _childrenOf(process.pid)) {
      Process.killPid(pid, ProcessSignal.sigterm);
    }
    process.kill(ProcessSignal.sigint);
    await process.exitCode.timeout(
      const Duration(seconds: 5),
      onTimeout: () => -1,
    );
    await log.flush();
    await log.close();
    final pid = File(pidFile);
    if (pid.existsSync()) pid.deleteSync();
  }
}

Future<int> _drive(String cmd, _Frames frames, Process process) async {
  final start = await frames.till(
    const Duration(seconds: 40),
    (f) => f['event'] == 'app.start',
  );
  if (start == null) {
    stdout.writeln('app not found on $serial; attach log tail:');
    stdout.writeln(_tail(logFile));
    return 1;
  }
  final params = (start['params'] as Map?) ?? const {};
  final appId = params['appId'] as String?;
  if (cmd == 'check') {
    stdout.writeln('appId: $appId');
    stdout.writeln('deviceId: ${params['deviceId']}');
    stdout.writeln('supportsRestart: ${params['supportsRestart']}');
    return 0;
  }
  if (appId == null) {
    stdout.writeln('app.start carried no appId');
    return 1;
  }
  // `app.restart` before the attach finishes its devFS sync answers
  // {"code":1,"message":"Device initialization has not completed."}, so
  // wait for app.started first.
  final started = await frames.till(
    const Duration(seconds: 90),
    (f) => f['event'] == 'app.started',
  );
  if (started == null) {
    stdout.writeln('attach never finished device initialization');
    stdout.writeln(_tail(logFile));
    return 1;
  }
  final deadline = DateTime.now().add(const Duration(seconds: 120));
  Future<bool> request() async {
    process.stdin.writeln(
      jsonEncode([
        {
          'id': 1,
          'method': 'app.restart',
          'params': {'appId': appId, 'fullRestart': cmd == 'restart'},
        },
      ]),
    );
    await process.stdin.flush();
    while (DateTime.now().isBefore(deadline)) {
      if (frames.isolateEvent) return true;
      if (frames.lost) return false;
      final frame = await frames.till(
        deadline.difference(DateTime.now()),
        (f) => f['id'] == 1,
      );
      if (frame == null) return false;
      final result = frame['result'];
      String? message;
      if (result is Map) {
        message = result['message'] as String?;
        final code = result['code'];
        if (message == null && (code == null || code == 0)) {
          // Plain ack; the isolate event still decides.
          return frames.isolateEventWithin(const Duration(seconds: 10));
        }
      }
      if (message != null && message.isNotEmpty) {
        if (message.contains('not completed')) {
          // Device init raced the request: wait and try once more.
          final again = await frames.till(
            const Duration(seconds: 60),
            (f) => f['event'] == 'app.started',
          );
          if (again != null) return request();
        }
        stdout.writeln('reload refused: $message');
        return false;
      }
      return frames.isolateEventWithin(const Duration(seconds: 10));
    }
    return false;
  }

  if (await request()) {
    stdout.writeln(
      '${cmd == 'restart' ? 'restart' : 'reload'} ok (isolate event)',
    );
    return 0;
  }
  stdout.writeln(unavailable);
  stdout.writeln('attach log tail:');
  stdout.writeln(_tail(logFile));
  return 3;
}

String _tail(String path, [int lines = 12]) {
  final f = File(path);
  if (!f.existsSync()) return '(no log)';
  final all = f.readAsLinesSync();
  final from = all.length > lines ? all.length - lines : 0;
  return all.sublist(from).join('\n');
}

Future<List<int>> _childrenOf(int pid) async {
  try {
    final r = await Process.run('ps', ['-o', 'pid=', '--ppid', '$pid']);
    return r.stdout
        .toString()
        .split('\n')
        .map((l) => int.tryParse(l.trim()))
        .whereType<int>()
        .toList();
  } catch (_) {
    return const [];
  }
}

void _killStaleAttach() {
  final f = File(pidFile);
  if (!f.existsSync()) return;
  final pid = int.tryParse(f.readAsStringSync().trim());
  if (pid != null) Process.killPid(pid);
  f.deleteSync();
}

/// Newline-delimited `flutter attach --machine` frames, plus the two raw
/// markers the reload probe waits on.
class _Frames {
  final _queue = <Map<String, dynamic>>[];
  Completer<void>? _wake;
  bool isolateEvent = false;
  bool lost = false;

  void add(Map<String, dynamic> f) {
    _queue.add(f);
    _wake?.complete();
    _wake = null;
  }

  void raw(String _) {
    // Raw lines only feed the log plus the markers above.
  }

  Future<Map<String, dynamic>?> till(
    Duration window,
    bool Function(Map<String, dynamic>) test,
  ) async {
    final deadline = DateTime.now().add(window);
    while (true) {
      for (var i = 0; i < _queue.length; i++) {
        if (test(_queue[i])) return _queue.removeAt(i);
      }
      final left = deadline.difference(DateTime.now());
      if (left.isNegative) return null;
      final w = Completer<void>();
      _wake = w;
      try {
        await w.future.timeout(left);
      } on TimeoutException {
        return null;
      }
    }
  }

  Future<bool> isolateEventWithin(Duration window) async {
    final deadline = DateTime.now().add(window);
    while (!isolateEvent) {
      final left = deadline.difference(DateTime.now());
      if (left.isNegative) return false;
      final w = Completer<void>();
      _wake = w;
      try {
        await w.future.timeout(left);
      } on TimeoutException {
        return false;
      }
    }
    return true;
  }
}
