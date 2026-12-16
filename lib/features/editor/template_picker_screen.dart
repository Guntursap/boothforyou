import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/catalogue/models.dart';
import '../../core/env/app_env.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/providers/app_providers.dart';
import '../../l10n/strings.dart';
import 'picker/category_chips.dart';
import 'picker/picker_card.dart';
import 'picker/picker_categories.dart';

/// Template picker: one chip row (Siap pakai + categories) + previews.
/// Siap pakai lists ready-made presets — one card per non-plain skin on
/// Classic Strip (3 foto), matching the original Play picker. Other
/// categories show schematic minis. Tapping a card creates a project
/// and opens the editor.
class TemplatePickerScreen extends ConsumerStatefulWidget {
  final AppEnv env;
  const TemplatePickerScreen({super.key, required this.env});
  @override
  ConsumerState<TemplatePickerScreen> createState() =>
      _TemplatePickerScreenState();
}

class _TemplatePickerScreenState extends ConsumerState<TemplatePickerScreen> {
  /// 'presets', 'all', or a template category. Default matches Play.
  String _category = 'presets';
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _pickCategory(String next) {
    if (next == _category) return;
    setState(() => _category = next);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final catalogueAsync = ref.watch(catalogueProvider);
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'templatesTitle'))),
      body: catalogueAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) =>
            Center(child: Text(tr(context, 'updateErrorGeneric'))),
        data: (cat) {
          final season = cat.activeEvent(DateTime.now())?.season;
          final presetSkins = [
            for (final s in cat.bingkaiSkins(season))
              if (s.id != 'plain') s,
          ];
          final base = cat.templateById('strip_classic_3') ??
              (cat.templates.isNotEmpty ? cat.templates.first : null);

          final List<LayoutTemplate> items;
          if (_category == 'presets') {
            items = [
              if (base != null) ...[for (final _ in presetSkins) base],
            ];
          } else if (_category == 'all') {
            items = cat.templates;
          } else {
            items =
                cat.templates.where((t) => t.category == _category).toList();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryChips(
                labels: pickerChipOrder,
                titleOf: (c) => tr(context, pickerCategoryKeys[c] ?? 'all'),
                selected: _category,
                onPick: _pickCategory,
              ),
              Expanded(
                child: GridView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.gapL,
                    AppTokens.gap,
                    AppTokens.gapL,
                    AppTokens.pad,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.62,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    if (_category == 'presets' && base != null) {
                      final skin = presetSkins[i];
                      return PickerCard(
                        template: base,
                        catalogue: cat,
                        env: widget.env,
                        skin: skin,
                        dressed: true,
                        titleOverride: skin.name,
                      );
                    }
                    return PickerCard(
                      template: items[i],
                      catalogue: cat,
                      env: widget.env,
                      skin: null,
                      dressed: false,
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
