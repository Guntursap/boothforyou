import 'dart:io';

import 'package:flutter/material.dart';

import '../../../l10n/strings.dart';
import '../booth_review_screen.dart';

/// Buka review hasil jepretan; hapus foto yang tidak dipakai. Mengembalikan
/// daftar foto yang diterima, atau null bila batal.
Future<List<File>?> openBoothReview(
    BuildContext context, List<File> shots) async {
  final use = await Navigator.of(context).push<List<File>>(
    MaterialPageRoute(builder: (_) => BoothReviewScreen(files: shots)),
  );
  for (final f in shots) {
    if (use == null || !use.contains(f)) {
      try {
        await f.delete();
      } catch (_) {}
    }
  }
  return use;
}

/// Snackbar gagal jepret (kamera menolak atau hasil kosong).
void showCaptureFailed(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr(context, 'captureFail'))));
}
