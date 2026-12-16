import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public client-side config. Mirrors the bundled `.env` contract from the
/// 1.2.4 XAPK: every key has a code default so a missing key never crashes.
/// Nothing here is secret — the file ships inside the binary.
class AppEnv {
  final String sentryDsn;
  final double sentryTracesRate;
  final bool debugOverlay;

  /// Basis URL API skin unduhan (`https://host` tanpa slash akhir).
  /// Kosong = fitur mati; app hanya memakai skin bundled.
  final String skinsApiBase;

  /// Repo GitHub (`owner/name`) sumber rilis APK. Kosong = fitur update mati.
  final String appUpdateRepo;

  const AppEnv({
    required this.sentryDsn,
    required this.sentryTracesRate,
    required this.debugOverlay,
    this.skinsApiBase = '',
    this.appUpdateRepo = '',
  });

  factory AppEnv.fromDotEnv() {
    return AppEnv(
      sentryDsn: dotenv.env['SENTRY_DSN'] ?? '',
      sentryTracesRate:
          double.tryParse(dotenv.env['SENTRY_TRACES_SAMPLE_RATE'] ?? '') ?? 0,
      debugOverlay:
          (dotenv.env['DEBUG_OVERLAY'] ?? 'false').toLowerCase() == 'true',
      skinsApiBase: dotenv.env['SKINS_API_BASE'] ?? '',
      appUpdateRepo: dotenv.env['APP_UPDATE_REPO'] ?? '',
    );
  }
}
