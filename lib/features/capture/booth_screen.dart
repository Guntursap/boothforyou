import 'dart:io';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';
import 'booth/booth_body.dart';
import 'booth/booth_camera.dart';
import 'booth/booth_review_flow.dart';
import 'booth_session.dart';
import 'camera_permission_view.dart';

/// In-app photo booth: full-bleed preview, right control rail (frames
/// left, adjustable timer, flash, flip), big shutter, close button.
/// Shutter runs the countdown + burst of `frames` shots, then opens the
/// per-shot review; accepted shots pop back to the editor as a `List<File>`.
class BoothScreen extends StatefulWidget {
  final int frames;

  const BoothScreen({super.key, required this.frames});

  @override
  State<BoothScreen> createState() => _BoothScreenState();
}

class _BoothScreenState extends State<BoothScreen> {
  CameraController? _controller;
  bool _denied = false;
  bool _running = false;
  bool _timerMenu = false;
  bool _white = false;
  int? _count;
  int _taken = 0;
  int _timer = 3;
  FlashMode _flash = FlashMode.off;
  int _lens = 0;
  List<CameraDescription> _lenses = const [];

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// Front lens has no hardware flash: the screen goes white instead.
  bool get _front {
    if (_lenses.isEmpty || _lens >= _lenses.length) return false;
    return _lenses[_lens].lensDirection == CameraLensDirection.front;
  }

  Future<void> _start() async {
    setState(() {
      _denied = false;
      _controller?.dispose();
      _controller = null;
    });
    final result = await startBoothCamera(lens: _lens, flash: _flash);
    if (!mounted) return;
    setState(() {
      _lenses = result.lenses;
      if (_lenses.isNotEmpty && _lens >= _lenses.length) _lens = 0;
      _controller = result.controller;
      _denied = result.denied;
    });
  }

  /// Countdown + burst for [frames] slots. Null = camera refused.
  Future<List<File>?> _burst(int frames) async {
    final controller = _controller;
    if (controller == null) return null;
    setState(() {
      _running = true;
      _taken = 0;
      _count = null;
      _timerMenu = false;
    });
    final shots = await runBoothCapture(
      controller: controller,
      frames: frames,
      timer: _timer,
      whiteFlash: _front,
      onFlash: (on) {
        if (mounted) setState(() => _white = on);
      },
      onCount: (s) {
        if (mounted) setState(() => _count = s);
      },
      onShot: (taken) {
        if (mounted) {
          setState(() {
            _taken = taken;
            _count = null;
          });
        }
      },
    );
    if (!mounted) return null;
    setState(() {
      _running = false;
      _count = null;
      _white = false;
    });
    return shots;
  }

  Future<void> _shutter() async {
    if (_controller == null || _running) return;
    final shots = await _burst(widget.frames);
    if (!mounted) return;
    if (shots == null || shots.isEmpty) {
      showCaptureFailed(context);
      return;
    }
    await _review(shots);
  }

  /// Review loop: "Ulangi" retakes only the shown shot, keeping the rest.
  Future<void> _review(List<File> shots) async {
    while (mounted) {
      final result = await openBoothReview(context, shots);
      if (!mounted) return;
      final retake = result?.retake;
      if (retake != null) {
        final fresh = await _burst(1);
        if (!mounted) return;
        if (fresh == null || fresh.isEmpty) {
          showCaptureFailed(context);
          continue;
        }
        _discard(shots[retake]);
        shots[retake] = fresh.first;
        continue;
      }
      final use = result?.use;
      if (use != null) {
        Navigator.of(context).pop(use);
        return;
      }
      for (final f in shots) {
        _discard(f);
      }
      return;
    }
  }

  void _pickTimer(int seconds) {
    setState(() {
      _timer = seconds;
      _timerMenu = false;
    });
  }

  void _cycleFlash() async {
    final next = nextFlashMode(_flash);
    setState(() => _flash = next);
    try {
      await _controller?.setFlashMode(next);
    } catch (_) {}
  }

  void _flip() {
    if (_lenses.length < 2 || _running) return;
    _lens = (_lens + 1) % _lenses.length;
    _start();
  }

  String _timerLabel(BuildContext context) => _timer == 0
      ? tr(context, 'timerOff')
      : '$_timer ${tr(context, 'secSuffix')}';

  @override
  Widget build(BuildContext context) {
    if (_denied) {
      return CameraPermissionView(onRetry: _start);
    }
    return BoothBody(
      controller: _controller,
      frames: widget.frames,
      running: _running,
      count: _count,
      taken: _taken,
      white: _white,
      timerLabel: _timerLabel(context),
      timerMenu: _timerMenu,
      flash: _flash,
      onClose: () => Navigator.pop(context),
      onShutter: _running ? null : _shutter,
      onFlash: _running ? null : _cycleFlash,
      onFlip: _running ? null : _flip,
      onTimer: _running ? null : () => setState(() => _timerMenu = !_timerMenu),
      onTimerPick: _pickTimer,
    );
  }
}

/// Best-effort delete: a file the OS still holds is left to the cache dir.
void _discard(File file) {
  file.delete().catchError((_) => file);
}
