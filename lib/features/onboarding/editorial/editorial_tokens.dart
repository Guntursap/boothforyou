import 'package:material_ui/material_ui.dart';

/// Warna + ukuran onboarding editorial.
///
/// Latar sengaja tetap hitam di tema terang maupun gelap (keputusan
/// desain), jadi konstanta di sini bukan token tema.
abstract final class EditorialTokens {
  static const bg = Color(0xFF0C0C0E);
  static const ink = Color(0xFFFFFFFF);
  static const muted = Color(0xFF9C9CA3);
  static const orange = Color(0xFFF0A35E);
  static const pink = Color(0xFFF472B6);
  static const tosca = Color(0xFF2DD4BF);
  static const pad = 24.0;

  /// Lebar kolom konten maksimum; desktop tidak melar selebar layar.
  static const colMax = 560.0;
}
