import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/image/photo_source.dart';

const _sampleCount = 6;

/// Foto contoh `assets/onboarding/sample_N.webp` (512×512) sebagai
/// [PhotoSource]. Dipakai bergilir supaya tiap strip beda wajah.
PhotoSource onboardingPhoto(int index) {
  final path = 'assets/onboarding/sample_${index % _sampleCount + 1}.webp';
  return PhotoSource(
    image: AssetImage(path),
    key: path,
    readBytes: () async {
      final data = await rootBundle.load(path);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    },
  );
}
