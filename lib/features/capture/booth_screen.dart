
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'booth/booth_body.dart';
import 'booth/booth_camera.dart';
import 'booth/booth_capture_flow.dart';
import 'booth/booth_review_flow.dart';
import 'camera_permission_view.dart';

/// In-app photo booth: full-bleed preview, right control rail (frames
/// left, countdown length, flash, flip), big shutter, close button.
/// Shutter runs countdown + burst, then opens review; accepted shots pop
/// back to the editor as a `List<File>`.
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
  int? _count;
  int _taken = 0;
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

  Future<void> _shutter() async {
    final controller = _controller;
    if (controller == null || _running) return;
    setState(() {
      _running = true;
      _taken = 0;
      _count = null;
    });
    final shots = await runBoothFlow(
      controller: controller,
      frames: widget.frames,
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
    if (!mounted) return;
    setState(() {
      _running = false;
      _count = null;
    });
    if (shots == null || shots.isEmpty) {
      showCaptureFailed(context);
      return;
    }
    final use = await openBoothReview(context, shots);
    if (use != null && mounted) Navigator.of(context).pop(use);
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
      flash: _flash,
      onClose: () => Navigator.pop(context),
      onShutter: _running ? null : _shutter,
      onFlash: _running ? null : _cycleFlash,
      onFlip: _running ? null : _flip,
    );
  }
}
