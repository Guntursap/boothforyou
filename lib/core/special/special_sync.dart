import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'anniversary.dart';

/// Konfigurasi Mode Spesial dari API (`GET <SKINS_API_BASE>/v1/special`).
/// Field yang tidak ada di JSON dibiarkan seperti nilai lokal; field kosong
/// atau `null` berarti menghapus nilai.
class SpecialConfig {
  final bool hasAnniversary;
  final String anniversary; // 'yyyy-MM-dd' atau ''
  final bool hasPin;
  final String pin; // '' atau 4 digit
  final bool hasMessage;
  final String message;

  const SpecialConfig({
    this.hasAnniversary = false,
    this.anniversary = '',
    this.hasPin = false,
    this.pin = '',
    this.hasMessage = false,
    this.message = '',
  });

  bool get isEmpty => !hasAnniversary && !hasPin && !hasMessage;

  factory SpecialConfig.parse(Map<String, dynamic> json) {
    var hasA = false;
    var a = '';
    if (json.containsKey('anniversary')) {
      final raw = json['anniversary'];
      final s = raw == null ? '' : raw.toString().trim();
      if (s.isEmpty) {
        hasA = true;
      } else {
        final d = parseIsoDay(s);
        // Tanggal rusak diabaikan supaya payload jelek tidak menghapus data.
        if (d != null) {
          hasA = true;
          a = formatIsoDay(d);
        }
      }
    }

    var hasP = false;
    var p = '';
    if (json.containsKey('pin')) {
      final raw = json['pin'];
      if (raw == null) {
        hasP = true;
      } else {
        final s = raw is int
            ? raw.toString().padLeft(4, '0')
            : raw.toString().trim();
        if (s.isEmpty) {
          hasP = true;
        } else if (RegExp(r'^\d{4}$').hasMatch(s)) {
          hasP = true;
          p = s;
        }
      }
    }

    var hasM = false;
    var m = '';
    if (json.containsKey('message')) {
      hasM = true;
      m = json['message']?.toString() ?? '';
    }

    return SpecialConfig(
      hasAnniversary: hasA,
      anniversary: a,
      hasPin: hasP,
      pin: p,
      hasMessage: hasM,
      message: m,
    );
  }
}

class SpecialSync {
  SpecialSync({required this.base, http.Client? client})
      : _client = client ?? http.Client();

  final String base;
  final http.Client _client;

  /// null = fitur mati / gagal / payload tidak valid (nilai lokal dipertahankan).
  Future<SpecialConfig?> fetch() async {
    if (base.isEmpty) return null;
    try {
      final res = await _client.get(Uri.parse('$base/v1/special'));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final cfg = SpecialConfig.parse(decoded);
      return cfg.isEmpty ? null : cfg;
    } catch (err) {
      debugPrint('special sync gagal: $err');
      return null;
    }
  }

  void close() => _client.close();
}
