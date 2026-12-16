enum UpdateError {
  network,
  server,
  checksum,
  invalidApk,
  permissionDenied,
  installFailed,
  storage,
}

/// Kegagalan bertipe dari alur cek/unduh update.
class UpdateException implements Exception {
  const UpdateException(this.error, [this.detail = '']);

  final UpdateError error;
  final String detail;

  @override
  String toString() =>
      'UpdateException(${error.name}${detail.isEmpty ? '' : ': $detail'})';
}

/// Satu rilis GitHub yang lolos semua aturan (tag, asset `.apk`, digest).
class AppRelease {
  const AppRelease({
    required this.tag,
    required this.versionName,
    required this.buildNumber,
    required this.notes,
    required this.apkUrl,
    required this.apkSize,
    required this.sha256,
  });

  /// Tag rilis apa adanya, mis. `v0.0.2+2`; dipakai untuk "lewati versi ini".
  final String tag;
  final String versionName;
  final int buildNumber;
  final String notes;
  final Uri apkUrl;

  /// Ukuran byte yang diumumkan asset.
  final int apkSize;

  /// SHA-256 heksadesimal huruf kecil dari `digest` asset.
  final String sha256;
}
