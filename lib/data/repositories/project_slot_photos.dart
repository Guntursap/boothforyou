import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/image/photo_source.dart';
import '../models/project.dart';
import 'project_photos.dart';
import 'project_repository.dart';

/// Toko foto proyek; test menggantinya dengan folder temp.
final projectPhotosProvider =
    FutureProvider<ProjectPhotos>((_) => ProjectPhotos.open());

/// Foto slot satu proyek untuk tile Home; null = slot kosong/berkas hilang.
final slotPhotosProvider = FutureProvider.autoDispose
    .family<List<PhotoSource?>, String>((ref, projectId) async {
  final store = ref.watch(projectPhotosProvider.future);
  Project? project;
  for (final p in ref.watch(projectsProvider)) {
    if (p.id == projectId) {
      project = p;
      break;
    }
  }
  if (project == null) return const [];
  final files = await (await store).load(projectId, project.photoNames);
  return [for (final f in files) f == null ? null : _source(f)];
});

/// Sumber foto tile. Key memuat ukuran + mtime berkas supaya foto yang
/// ditimpa di tempat (`slot0.jpg`) tidak diambil dari cache decode lama;
/// fallback decode dibatasi 512 px karena tile kecil.
PhotoSource _source(File f) {
  final stat = f.statSync();
  return PhotoSource(
    image: ResizeImage(FileImage(f),
        width: 512, height: 512, policy: ResizeImagePolicy.fit),
    key: '${f.path}?${stat.size}-${stat.modified.millisecondsSinceEpoch}',
    readBytes: f.readAsBytes,
  );
}
