import 'package:material_ui/material_ui.dart';

/// Pembungkus gestur ring: tap = replay intro, drag/fling = putar yaw.
class RingGesture extends StatelessWidget {
  final VoidCallback onTap;
  final ValueChanged<double> onDrag;
  final ValueChanged<double> onFling;
  final Widget child;

  const RingGesture({
    super.key,
    required this.onTap,
    required this.onDrag,
    required this.onFling,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onPanUpdate: (d) => onDrag(d.delta.dx),
      onPanEnd: (d) => onFling(d.velocity.pixelsPerSecond.dx),
      child: child,
    );
  }
}
