import 'package:material_ui/material_ui.dart';

/// Panel mini tile background: near-black in dark mode, warm paper in
/// light mode, like the original carousel tiles.
Color panelTileBg(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFF1C1C1E)
    : const Color(0xFFE9E4DE);
