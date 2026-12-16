import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/providers/app_providers.dart';
import 'github_releases.dart';
import 'update_models.dart';
import 'update_service.dart';

/// Fitur update hanya ada saat repo valid dan build Android.
final appUpdateSupportedProvider = Provider<bool>((ref) {
  final repo = ref.watch(envProvider).appUpdateRepo;
  return RegExp(updateRepoPattern).hasMatch(repo) &&
      defaultTargetPlatform == TargetPlatform.android;
});

final appUpdateServiceProvider = Provider<UpdateService>((ref) {
  final repo = ref.watch(envProvider).appUpdateRepo;
  final client = http.Client();
  ref.onDispose(client.close);
  return UpdateService(
    repo: repo,
    client: client,
    cacheDir: getApplicationCacheDirectory,
    packageInfo: PackageInfo.fromPlatform,
  );
});

enum UpdatePhase {
  idle,
  checking,
  found,
  downloading,
  ready,
  installing,
  installed,
  upToDate,
  failed,
}

class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.idle,
    this.release,
    this.currentVersion = '',
    this.received = 0,
    this.total = 0,
    this.error,
    this.installStatus,
  });

  const UpdateState.initial() : this();

  final UpdatePhase phase;
  final AppRelease? release;
  final String currentVersion;
  final int received;
  final int total;
  final UpdateError? error;
  final InstallStatus? installStatus;

  /// 0..100; 0 saat total belum diketahui.
  int get percent =>
      total <= 0 ? 0 : (received * 100 ~/ total).clamp(0, 100);
}

final appUpdateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

enum _Action { check, download, install }

class UpdateController extends Notifier<UpdateState> {
  _Action _lastAction = _Action.check;
  bool _checkedOnStart = false;
  File? _apk;

  @override
  UpdateState build() => const UpdateState.initial();

  /// Cek sekali per proses untuk sheet otomatis Home. Gagal/skip/upToDate
  /// tidak menyentuh UI; hanya kandidat baru yang mengembalikan release.
  Future<AppRelease?> checkOnStart() async {
    if (_checkedOnStart) return null;
    _checkedOnStart = true;
    if (!ref.read(appUpdateSupportedProvider)) return null;
    try {
      final service = ref.read(appUpdateServiceProvider);
      final current = await service.currentVersion();
      if (current == null) return null;
      final release = await service.check(current: current);
      if (release == null) return null;
      if (release.tag ==
          ref.read(prefsServiceProvider).updateSkippedTag) {
        return null;
      }
      _lastAction = _Action.check;
      state = UpdateState(
        phase: UpdatePhase.found,
        release: release,
        currentVersion: current.versionName,
      );
      return release;
    } catch (_) {
      return null;
    }
  }

  Future<void> check() async {
    if (!ref.read(appUpdateSupportedProvider)) return;
    _lastAction = _Action.check;
    state = const UpdateState(phase: UpdatePhase.checking);
    final service = ref.read(appUpdateServiceProvider);
    final current = await service.currentVersion();
    if (current == null) {
      state = const UpdateState(phase: UpdatePhase.upToDate);
      return;
    }
    try {
      final release = await service.check(current: current);
      state = release == null
          ? UpdateState(
              phase: UpdatePhase.upToDate,
              currentVersion: current.versionName,
            )
          : UpdateState(
              phase: UpdatePhase.found,
              release: release,
              currentVersion: current.versionName,
            );
    } on UpdateException catch (e) {
      state = UpdateState(
        phase: UpdatePhase.failed,
        currentVersion: current.versionName,
        error: e.error == UpdateError.network
            ? UpdateError.network
            : UpdateError.server,
      );
    } catch (_) {
      state = UpdateState(
        phase: UpdatePhase.failed,
        currentVersion: current.versionName,
        error: UpdateError.server,
      );
    }
  }

  Future<void> download() async {
    final release = state.release;
    if (release == null) return;
    if (state.phase != UpdatePhase.found &&
        state.phase != UpdatePhase.failed) {
      return;
    }
    _lastAction = _Action.download;
    final currentVersion = state.currentVersion;
    state = UpdateState(
      phase: UpdatePhase.downloading,
      release: release,
      currentVersion: currentVersion,
      total: release.apkSize,
    );
    try {
      final file = await ref.read(appUpdateServiceProvider).download(
            release,
            onProgress: (received, total) {
              if (!ref.mounted || state.phase != UpdatePhase.downloading) {
                return;
              }
              state = UpdateState(
                phase: UpdatePhase.downloading,
                release: release,
                currentVersion: currentVersion,
                received: received,
                total: total,
              );
            },
          );
      _apk = file;
      state = UpdateState(
        phase: UpdatePhase.ready,
        release: release,
        currentVersion: currentVersion,
        received: release.apkSize,
        total: release.apkSize,
      );
    } on UpdateException catch (e) {
      state = UpdateState(
        phase: UpdatePhase.failed,
        release: release,
        currentVersion: currentVersion,
        error: e.error,
      );
    } catch (_) {
      state = UpdateState(
        phase: UpdatePhase.failed,
        release: release,
        currentVersion: currentVersion,
        error: UpdateError.network,
      );
    }
  }

  Future<void> install() async {
    final release = state.release;
    final apk = _apk;
    if (release == null || apk == null) return;
    if (state.phase != UpdatePhase.ready &&
        state.phase != UpdatePhase.failed) {
      return;
    }
    _lastAction = _Action.install;
    final currentVersion = state.currentVersion;
    state = UpdateState(
      phase: UpdatePhase.installing,
      release: release,
      currentVersion: currentVersion,
    );
    InstallStatus status;
    try {
      status =
          await ref.read(appUpdateServiceProvider).install(apk, release.sha256);
    } catch (_) {
      status = InstallStatus.failed;
    }
    switch (status) {
      case InstallStatus.installed:
        _apk = null;
        await _deleteWorkDir();
        state = UpdateState(
          phase: UpdatePhase.installed,
          release: release,
          currentVersion: currentVersion,
          installStatus: status,
        );
      case InstallStatus.cancelled:
        state = UpdateState(
          phase: UpdatePhase.ready,
          release: release,
          currentVersion: currentVersion,
          installStatus: status,
        );
      case InstallStatus.permissionDenied:
        state = UpdateState(
          phase: UpdatePhase.failed,
          release: release,
          currentVersion: currentVersion,
          error: UpdateError.permissionDenied,
          installStatus: status,
        );
      case InstallStatus.invalid:
      case InstallStatus.checksumMismatch:
        _apk = null;
        await _deleteWorkDir();
        _lastAction = _Action.check;
        state = UpdateState(
          phase: UpdatePhase.failed,
          release: release,
          currentVersion: currentVersion,
          error: status == InstallStatus.invalid
              ? UpdateError.invalidApk
              : UpdateError.checksum,
          installStatus: status,
        );
      case InstallStatus.failed:
        state = UpdateState(
          phase: UpdatePhase.failed,
          release: release,
          currentVersion: currentVersion,
          error: UpdateError.installFailed,
          installStatus: status,
        );
    }
  }

  Future<void> retry() async {
    if (state.phase != UpdatePhase.failed) return;
    switch (_lastAction) {
      case _Action.check:
        await check();
      case _Action.download:
        await download();
      case _Action.install:
        await install();
    }
  }

  Future<void> skip() async {
    final release = state.release;
    if (release == null) return;
    await ref.read(prefsServiceProvider).setUpdateSkippedTag(release.tag);
    state = const UpdateState.initial();
  }

  Future<void> _deleteWorkDir() async {
    try {
      final base = await ref.read(appUpdateServiceProvider).cacheDir();
      final dir = Directory('${base.path}/app-update');
      if (await dir.exists()) await dir.delete(recursive: true);
    } catch (_) {
      // Best effort: sisa file cache tidak boleh menggagalkan state.
    }
  }
}
