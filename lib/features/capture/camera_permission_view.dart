import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// Shown when the camera can't start (permission denied, no lens).
/// Mirrors `camera_permission_view.dart`: explain, retry, done.
class CameraPermissionView extends StatelessWidget {
  final VoidCallback onRetry;

  const CameraPermissionView({super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(Icons.videocam_off_outlined,
                  size: 48, color: Theme.of(context).colorScheme.primary),
            ),
            SizedBox(height: 24),
            Text(
              tr(context, 'needCamera'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 8),
            Text(
              tr(context, 'needCameraSub'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 24),
            SizedBox(
              width: 220,
              child: FilledButton(
                onPressed: onRetry,
                child: Text(tr(context, 'retry')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
