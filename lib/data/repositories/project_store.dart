import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/app_providers.dart';
import '../models/project.dart';
import '../services/preferences_service.dart';

/// Storage proyek. `ProjectsNotifier` hanya pegang state + panggil ini;
/// ganti storage (file, DB, cloud) tanpa sentuh notifier.
///
/// `load()` sinkron dan non-blocking: store async (DB/cloud) wajib
/// menghangatkan cache dulu atau di-override dengan memory store
/// yang sudah terisi (pola test).
abstract class ProjectStore {
  List<Project> load();
  Future<void> save(List<Project> projects);
}

/// Store SharedPreferences: satu string-list JSON, key `projects_v1`.
class SharedPrefsProjectStore implements ProjectStore {
  SharedPrefsProjectStore(this._svc);

  final PreferencesService _svc;

  static const key = 'projects_v1';

  @override
  List<Project> load() => _svc
      .stringList(key)
      .map((r) {
        try {
          return Project.fromJson(jsonDecode(r) as Map<String, dynamic>);
        } catch (_) {
          return null;
        }
      })
      .whereType<Project>()
      .toList();

  @override
  Future<void> save(List<Project> projects) => _svc.setStringList(
      key, [for (final p in projects) jsonEncode(p.toJson())]);
}

/// In-memory store untuk test/preview. Isi awal via [seed].
class MemoryProjectStore implements ProjectStore {
  MemoryProjectStore([List<Project>? seed]) : _rows = [...?seed];

  List<Project> _rows;

  @override
  List<Project> load() => [..._rows];

  @override
  Future<void> save(List<Project> projects) async {
    _rows = [...projects];
  }
}

final projectStoreProvider = Provider<ProjectStore>(
    (ref) => SharedPrefsProjectStore(ref.watch(prefsServiceProvider)));
