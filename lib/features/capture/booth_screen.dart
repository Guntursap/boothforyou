import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import 'booth_review_screen.dart';
import 'booth_session.dart';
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
    try {
      _lenses = await availableCameras();
      if (_lenses.isEmpty) {
        if (mounted) setState(() => _denied = true);
        return;
      }
      if (_lens >= _lenses.length) _lens = 0;
      final controller = CameraController(
        _lenses[_lens],
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      await controller.setFlashMode(_flash);
      if (mounted) setState(() => _controller = controller);
    } on CameraException catch (e) {
      if (e.code.contains('denied') ||
          e.code.contains('Permission')) {
        if (mounted) setState(() => _denied = true);
      } else if (mounted) {
        setState(() => _denied = true);
      }
    } catch (_) {
      if (mounted) setState(() => _denied = true);
    }
  }

  Future<void> _shutter() async {
    final controller = _controller;
    if (controller == null || _running) return;
    setState(() {
      _running = true;
      _taken = 0;
      _count = null;
    });
    final shots = await runBoothCapture(
      controller: controller,
      frames: widget.frames,
      onTick: (s) async {
        if (!mounted) return;
        setState(() => _count = s);
        await Future.delayed(const Duration(seconds: 1));
      },
      onShot: (taken, _) {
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
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(tr(context, 'captureFail'))));
      return;
    }
    final use = await Navigator.of(context).push<List<File>>(
      MaterialPageRoute(
          builder: (_) => BoothReviewScreen(files: shots)),
    );
    for (final f in shots) {
      if (use == null || !use.contains(f)) {
        try {
          await f.delete();
        } catch (_) {}
      }
    }
    if (use != null && mounted) Navigator.of(context).pop(use);
  }

  void _cycleFlash() async {
    const order = [FlashMode.off, FlashMode.auto, FlashMode.always];
    final next = order[(order.indexOf(_flash) + 1) % order.length];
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
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (controller != null && controller.value.isInitialized)
            const Positioned.fill(child: _PreviewFill())
          else
            Center(child: CircularProgressIndicator()),
          SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  icon: Icon(Icons.close,
                      color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
                Spacer(),
                _Rail(
                  framesLeft: widget.frames - _taken,
                  flash: _flash,
                  timerLabel: tr(context, 'timerSeconds'),
                  onFlash: _running ? null : _cycleFlash,
                  onFlip: _running ? null : _flip,
                ),
              ],
            ),
          ),
          if (_count != null)
            Center(
              child: Text(
                '$_count',
                style: TextStyle(
                  fontSize: 120,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            )
          else if (_running && _taken > 0)
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  '$_taken / ${widget.frames}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 40 + MediaQuery.of(context).padding.bottom,
            left: 0,
            right: 0,
            child: Center(
              child: _Shutter(
                  onTap: _running ? null : _shutter),
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-bleed cover preview bound to the ambient controller state.
class _PreviewFill extends StatelessWidget {
  const _PreviewFill();

  @override
  Widget build(BuildContext context) {
    final controller =
        context.findAncestorStateOfType<_BoothScreenState>()!._controller!;
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.previewSize!.width,
        height: controller.value.previewSize!.height,
        child: CameraPreview(controller),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  final int framesLeft;
  final FlashMode flash;
  final String timerLabel;
  final VoidCallback? onFlash;
  final VoidCallback? onFlip;

  const _Rail({
    required this.framesLeft,
    required this.flash,
    required this.timerLabel,
    required this.onFlash,
    required this.onFlip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 56, right: 12),
      child: Column(
        children: [
          _RailButton(
            icon: Icons.image_outlined,
            label: '$framesLeft',
            onTap: null,
          ),
          SizedBox(height: 12),
          _RailButton(
            icon: Icons.timer_outlined,
            label: timerLabel,
            onTap: null,
          ),
          SizedBox(height: 12),
          _RailButton(
            icon: switch (flash) {
              FlashMode.off => Icons.flash_off_outlined,
              FlashMode.auto => Icons.flash_auto_outlined,
              FlashMode.always => Icons.flash_on_outlined,
              _ => Icons.flash_off_outlined,
            },
            onTap: onFlash,
          ),
          SizedBox(height: 12),
          _RailButton(
            icon: Icons.cameraswitch_outlined,
            onTap: onFlip,
          ),
        ],
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final VoidCallback? onTap;

  const _RailButton({required this.icon, this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null && label == null ? 0.5 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              if (label != null)
                Text(
                  label!,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  final VoidCallback? onTap;

  const _Shutter({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 76,
        height: 76,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
        ),
        child: Center(
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: onTap == null
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
