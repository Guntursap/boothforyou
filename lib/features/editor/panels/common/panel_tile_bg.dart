import 'package:material_ui/material_ui.dart';

/// Panel mini tile background, from the theme's container role so the
/// light theme gets paper tiles instead of near-black ones.
Color panelTileBg(BuildContext context) =>
    Theme.of(context).colorScheme.surfaceContainer;
