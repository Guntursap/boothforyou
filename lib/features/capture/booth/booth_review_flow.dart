import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../l10n/strings.dart';
import '../booth_review_screen.dart';

/// Buka review hasil jepretan. Mengembalikan hasil pilihan user (pakai /
/// ulangi satu slot), atau null bila batal. File dibuang pemanggil, karena
/// retake harus menyimpan shot lain.
Future<BoothReviewResult?> openBoothReview(
    BuildContext context, List<File> shots) {
  return Navigator.of(context).push<BoothReviewResult>(
    MaterialPageRoute(builder: (_) => BoothReviewScreen(files: shots)),
  );
}

/// Snackbar gagal jepret (kamera menolak atau hasil kosong).
void showCaptureFailed(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'captureFail'))));
}
