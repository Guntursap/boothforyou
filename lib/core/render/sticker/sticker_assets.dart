import '../../catalogue/models.dart';

/// Semua path gambar yang dipakai skin: item stiker + decor.
Set<String> resolveStickerAssets(SkinDef skin) {
  final stickers = skin.raw['stickers'] as Map?;
  final items = (stickers?['items'] as List?) ?? const [];
  final decor = (skin.raw['decor'] as List?) ?? const [];
  return {
    for (final Map it in items)
      if (it['asset'] is String) it['asset'] as String,
    for (final m in decor)
      if (m is Map && m['asset'] is String) m['asset'] as String,
  };
}
