import 'package:material_ui/material_ui.dart';

/// Bottom-right chrome toggle for the preview screen.
///
/// Pure view: [chrome] is the current mode, [onTap] flips it. 48 px tall
/// and pinned to the corner so its bounds can be read off a capture and
/// tapped without guessing.
class PreviewToggleButton extends StatelessWidget {
  final bool chrome;
  final VoidCallback onTap;

  const PreviewToggleButton({
    super.key,
    required this.chrome,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: SizedBox(
        height: 48,
        child: TextButton(
          onPressed: onTap,
          child: Text('chrome ${chrome ? 'on' : 'off'}'),
        ),
      ),
    );
  }
}

/// Quadrant labels (TL, TR, BL, BR) over a zoomed capture, so a screenshot
/// can name the quadrant it shows.
class PreviewQuadrantLabels extends StatelessWidget {
  const PreviewQuadrantLabels({super.key});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 12,
      color: Theme.of(context).colorScheme.onSurface,
    );
    const pad = 8.0;
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            left: pad,
            top: pad,
            child: Text('TL', style: style),
          ),
          Positioned(
            right: pad,
            top: pad,
            child: Text('TR', style: style),
          ),
          Positioned(
            left: pad,
            bottom: pad,
            child: Text('BL', style: style),
          ),
          Positioned(
            right: pad,
            bottom: pad,
            child: Text('BR', style: style),
          ),
        ],
      ),
    );
  }
}
