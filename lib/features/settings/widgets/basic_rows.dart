import 'package:material_ui/material_ui.dart';

/// Baris pengaturan yang bisa ditekan: ikon primary, judul, subjudul
/// opsional, chevron.
class SettingsNavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;

  /// Subjudul tebal + warna onSurface (nilai terpilih), bukan muted.
  final bool subtitleBold;
  final VoidCallback onTap;

  const SettingsNavRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleBold = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(title),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: TextStyle(
                color: subtitleBold ? scheme.onSurface : scheme.onSurfaceVariant,
                fontWeight: subtitleBold ? FontWeight.bold : null,
              ),
            ),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

/// Baris informasi tanpa aksi: ikon primary, judul, nilai di kanan.
class SettingsValueRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const SettingsValueRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: scheme.primary),
      title: Text(title),
      trailing: Text(
        value,
        style: TextStyle(color: scheme.onSurfaceVariant),
      ),
    );
  }
}
