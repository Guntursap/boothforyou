import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'anniversary.dart';

/// Konfigurasi Mode Spesial dari API (`GET <SKINS_API_BASE>/v1/special`).
/// API adalah sumber kebenaran: field yang tidak ada berarti kosong.
class SpecialConfig {
  final DateTime? anniversary;
  final String pin; // '' atau 4 digit
  final String message;

  const SpecialConfig({
    this.anniversary,
    this.pin = '',
    this.message = '',
  });

  factory SpecialConfig.parse(Map<String, dynamic> json) {
    final rawDate = json['anniversary']?.toString().trim() ?? '';
    final rawPin = json['pin']?.toString().trim() ?? '';
    return SpecialConfig(
      anniversary: parseIsoDay(rawDate),
      pin: RegExp(r'^\d{4}$').hasMatch(rawPin) ? rawPin : '',
      message: json['message']?.toString() ?? '',
    );
  }
}

class SpecialSnapshot {
  final int version;
  final SpecialConfig config;

  const SpecialSnapshot({required this.version, required this.config});
}

class SpecialSync {
  SpecialSync({required this.base, http.Client? client})
      : _client = client ?? http.Client();

  final String base;
  final http.Client _client;

  /// GET biasa; null = fitur mati / gagal / payload tidak valid.
  Future<SpecialSnapshot?> fetch() =>
      _get(Uri.parse('$base/v1/special'), timeout: const Duration(seconds: 10));

  /// Long-poll: server menahan request sampai versi berubah (atau timeout
  /// 25 detik di server). null = endpoint tidak ada / gagal.
  Future<SpecialSnapshot?> wait({required int since}) => _get(
        Uri.parse('$base/v1/special/wait?since=$since'),
        timeout: const Duration(seconds: 35),
      );

  Future<SpecialSnapshot?> _get(Uri uri, {required Duration timeout}) async {
    if (base.isEmpty) return null;
    try {
      final res = await _client.get(uri).timeout(timeout);
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final version =
          int.tryParse(res.headers['x-special-version'] ?? '') ?? -1;
      return SpecialSnapshot(
        version: version,
        config: SpecialConfig.parse(decoded),
      );
    } catch (err) {
      debugPrint('special sync gagal: $err');
      return null;
    }
  }

  void close() => _client.close();
}
