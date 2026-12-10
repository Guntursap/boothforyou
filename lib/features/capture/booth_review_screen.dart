import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../l10n/strings.dart';

/// What the review screen hands back: accept the shots, or retake the one
/// currently shown. Null (route pop without a value) = cancel.
class BoothReviewResult {
  final List<File>? use;
  final int? retake;

  const BoothReviewResult.accept(List<File> files)
      : use = files,
        retake = null;
  const BoothReviewResult.retakeAt(int index)
      : use = null,
        retake = index;
}

/// Shot review after a burst, one page per shot like the original: swipe
/// between them, "Ulangi" retakes only the shown shot, the bottom button
/// returns every shot to the editor.
class BoothReviewScreen extends StatefulWidget {
  final List<File> files;

  const BoothReviewScreen({super.key, required this.files});

  @override
  State<BoothReviewScreen> createState() => _BoothReviewScreenState();
}

class _BoothReviewScreenState extends State<BoothReviewScreen> {
  final PageController _pager = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final files = widget.files;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 28),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Text(
                  tr(context, 'reviewTitle'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Expanded(
              child: PageView.builder(
                controller: _pager,
                itemCount: files.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.file(
                      files[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                  ),
                ),
              ),
            ),
            TextButton.icon(
              onPressed: () => Navigator.pop(
                  context, BoothReviewResult.retakeAt(_index)),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: Text(
                tr(context, 'retake'),
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: scheme.primary,
                ),
                onPressed: () =>
                    Navigator.pop(context, BoothReviewResult.accept(files)),
                child: Text(
                  tr(context, 'usePhotos')
                      .replaceAll('{n}', '${files.length}'),
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
