import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public client-side config. Mirrors the bundled `.env` contract from the
/// 1.2.4 XAPK: every key has a code default so a missing key never crashes.
/// Nothing here is secret — the file ships inside the binary.
class AppEnv {
  final String catalogUrl;
  final String sentryDsn;
  final double sentryTracesRate;
  final bool debugOverlay;

  const AppEnv({
    required this.catalogUrl,
    required this.sentryDsn,
    required this.sentryTracesRate,
    required this.debugOverlay,
  });

  factory AppEnv.fromDotEnv() {
    return AppEnv(
      catalogUrl: dotenv.env['TEMPLATE_CATALOG_URL'] ?? '',
      sentryDsn: dotenv.env['SENTRY_DSN'] ?? '',
      sentryTracesRate:
          double.tryParse(dotenv.env['SENTRY_TRACES_SAMPLE_RATE'] ?? '') ?? 0,
      debugOverlay:
          (dotenv.env['DEBUG_OVERLAY'] ?? 'false').toLowerCase() == 'true',
    );
  }
}
