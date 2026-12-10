import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

/// Foto untuk pipeline gambar (`FilteredPhoto`, export).
///
/// [image] untuk tampilan fallback polos, [key] identitas cache
/// (path file, asset key, ...), [readBytes] untuk decode full-res.
/// Widget tidak pernah menyentuh `File` langsung — batas `File` hanya
/// di factory ini dan di mapping editor → canvas.
class PhotoSource {
  final ImageProvider image;
  final String key;
  final Future<Uint8List> Function() readBytes;

  const PhotoSource({
    required this.image,
    required this.key,
    required this.readBytes,
  });

  factory PhotoSource.file(File file) => PhotoSource(
        image: FileImage(file),
        key: file.path,
        readBytes: file.readAsBytes,
      );

  factory PhotoSource.memory(Uint8List bytes, String key) => PhotoSource(
        image: MemoryImage(bytes),
        key: key,
        readBytes: () async => bytes,
      );
}
