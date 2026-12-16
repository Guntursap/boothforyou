import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

import 'apk_download.dart';
import 'app_version.dart';
import 'github_releases.dart';
import 'update_models.dart';

/// Hasil serah-terima ke Android `PackageInstaller`.
enum InstallStatus {
  installed,
  cancelled,
  permissionDenied,
  invalid,
  checksumMismatch,
  failed,
}

/// Cek rilis, unduh APK, serahkan pemasangan ke kanal native.
class UpdateService {
  UpdateService({
    required this.repo,
    required this.client,
    required this.cacheDir,
    required this.packageInfo,
    MethodChannel? channel,
  }) : channel = channel ?? const MethodChannel('boothforyou/app_update');

  final String repo;
  final http.Client client;
  final Future<Directory> Function() cacheDir;
  final Future<PackageInfo> Function() packageInfo;
  final MethodChannel channel;

  bool get isSupported =>
      RegExp(updateRepoPattern).hasMatch(repo) &&
      defaultTargetPlatform == TargetPlatform.android;

  Future<AppVersion?> currentVersion() async {
    try {
      final info = await packageInfo();
      return AppVersion.fromPackage(info.version, info.buildNumber);
    } catch (_) {
      return null;
    }
  }

  Future<AppRelease?> check({AppVersion? current}) async {
    final version = current ?? await currentVersion();
    if (version == null) return null;
    return fetchLatestRelease(client: client, repo: repo, current: version);
  }

  Future<File> download(
    AppRelease release, {
    required void Function(int received, int total) onProgress,
  }) async {
    final base = await cacheDir();
    final downloader = ApkDownloader(
      client: client,
      dir: Directory('${base.path}/app-update'),
    );
    return downloader.download(release, onProgress: onProgress);
  }

  Future<InstallStatus> install(File apk, String sha256) async {
    try {
      final result = await channel.invokeMethod<Map<Object?, Object?>>(
        'install',
        {'path': apk.path, 'sha256': sha256},
      );
      return switch (result?['status']) {
        'installed' => InstallStatus.installed,
        'cancelled' => InstallStatus.cancelled,
        'permission_denied' => InstallStatus.permissionDenied,
        'invalid' => InstallStatus.invalid,
        'checksum_mismatch' => InstallStatus.checksumMismatch,
        _ => InstallStatus.failed,
      };
    } on PlatformException {
      return InstallStatus.failed;
    } on MissingPluginException {
      return InstallStatus.failed;
    }
  }
}
