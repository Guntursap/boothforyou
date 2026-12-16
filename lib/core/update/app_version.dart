/// Versi aplikasi yang bisa dibandingkan dari package info atau tag rilis.
class AppVersion {
  const AppVersion(this.major, this.minor, this.patch, this.build);

  final int major;
  final int minor;
  final int patch;

  /// versionCode Android; 0 bila tag tidak menyebut build.
  final int build;

  static final _tag = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$');
  static final _package = RegExp(r'^(\d+)\.(\d+)\.(\d+)$');

  /// `v1.2.3`/`1.2.3`/`v1.2.3+4`; null bila format lain.
  static AppVersion? tryParseTag(String tag) {
    final m = _tag.firstMatch(tag.trim());
    if (m == null) return null;
    return AppVersion(
      int.parse(m[1]!),
      int.parse(m[2]!),
      int.parse(m[3]!),
      m[4] == null ? 0 : int.parse(m[4]!),
    );
  }

  /// `PackageInfo.version` + `buildNumber`; null bila salah satu tidak
  /// berformat `X.Y.Z` dan angka.
  static AppVersion? fromPackage(String version, String buildNumber) {
    final m = _package.firstMatch(version.trim());
    if (m == null) return null;
    final build = int.tryParse(buildNumber.trim());
    if (build == null) return null;
    return AppVersion(
      int.parse(m[1]!),
      int.parse(m[2]!),
      int.parse(m[3]!),
      build,
    );
  }

  String get versionName => '$major.$minor.$patch';

  /// Lebih baru bila X.Y.Z lebih tinggi dan versionCode tidak turun, atau
  /// X.Y.Z sama dengan build lebih tinggi. Build lebih rendah selalu ditolak
  /// karena Android menolak pemasangan dengan versionCode menurun.
  bool isNewerThan(AppVersion other) {
    final head = _compareHead(other);
    if (head > 0) return build >= other.build;
    if (head == 0) return build > other.build;
    return false;
  }

  int _compareHead(AppVersion o) {
    if (major != o.major) return major - o.major;
    if (minor != o.minor) return minor - o.minor;
    return patch - o.patch;
  }

  @override
  String toString() => '$versionName+$build';
}
