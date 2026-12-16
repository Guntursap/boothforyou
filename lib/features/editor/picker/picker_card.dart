import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/catalogue_repository.dart';
import '../../../core/catalogue/models.dart';
import '../../../core/env/app_env.dart';
import '../../../core/special/anniversary.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../data/providers/app_providers.dart';
import '../../../l10n/strings.dart';
import '../../../widgets/ui/press_scale.dart';
import '../panels/common/panel_badges.dart';
import 'picker_actions.dart';
import 'picker_preview.dart';

/// Kartu picker template: preview + judul + jumlah foto. Tap membuat
/// proyek baru lalu membuka editor (dengan guard anti double-tap).
class PickerCard extends ConsumerStatefulWidget {
  final LayoutTemplate template;
  final Catalogue catalogue;
  final AppEnv env;
  final SkinDef? skin;
  final bool dressed;
  final String? titleOverride;

  const PickerCard({
    super.key,
    required this.template,
    required this.catalogue,
    required this.env,
    required this.skin,
    this.dressed = true,
    this.titleOverride,
  });

  @override
  ConsumerState<PickerCard> createState() => _PickerCardState();
}

class _PickerCardState extends ConsumerState<PickerCard> {
  bool _opening = false;

  String get _heroTag =>
      'picker-${widget.template.id}-${widget.skin?.id ?? 'plain'}-${widget.dressed}';

  Future<void> _handleTap(bool locked) async {
    if (_opening) return;
    _opening = true;
    try {
      await openPickedTemplate(
        context, ref, template: widget.template, catalogue: widget.catalogue,
        env: widget.env, skin: widget.skin, locked: locked, heroTag: _heroTag,
      );
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final title = widget.titleOverride ?? widget.template.name;
    final locked = specialLocked(
          pin: ref.watch(specialPinProvider),
          unlocked: ref.watch(specialUnlockedProvider),
        ) &&
        isTemplateLocked(widget.template.id);
    return PressScale(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        onTap: () => _handleTap(locked),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: _heroTag,
                      child: LayoutBuilder(
                        builder: (_, c) => PickerPreview(
                          template: widget.template,
                          skin: widget.skin ?? widget.catalogue.skins.first,
                          dressed: widget.dressed,
                          filter: widget.catalogue.filters.first,
                          width: c.maxWidth,
                        ),
                      ),
                    ),
                    if (locked)
                      const Positioned(
                        top: 6,
                        right: 6,
                        child: SpecialBadge(locked: true),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppTokens.gap),
            Text(
              title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: AppTokens.fontBody, fontWeight: FontWeight.w600, color: s.onSurface),
            ),
            Text(
              tr(context, 'photosCount').replaceAll('{n}', '${widget.template.slots.length}'),
              style: TextStyle(fontSize: AppTokens.fontMicro, color: s.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
