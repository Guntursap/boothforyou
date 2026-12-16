import 'package:material_ui/material_ui.dart';

import '../../../core/catalogue/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/strings.dart';
import 'layout/layout_tile.dart';

/// Layout carousel: same-category templates, orange active frame, auto-scroll
/// ke layout aktif saat panel dibuka atau pilihan berubah.
class LayoutPanel extends StatefulWidget {
  final List<LayoutTemplate> templates;
  final String activeId;
  final void Function(LayoutTemplate) onPick;
  final Set<String> lockedTemplateIds;

  const LayoutPanel({
    super.key,
    required this.templates,
    required this.activeId,
    required this.onPick,
    this.lockedTemplateIds = const {},
  });

  @override
  State<LayoutPanel> createState() => _LayoutPanelState();
}

class _LayoutPanelState extends State<LayoutPanel> {
  static const _tileStride = 76.0 + 9.0;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive(false));
  }

  @override
  void didUpdateWidget(LayoutPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeId != widget.activeId) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToActive(true));
    }
  }

  void _scrollToActive(bool animate) {
    if (!mounted || !_scroll.hasClients) return;
    final idx = widget.templates.indexWhere((t) => t.id == widget.activeId);
    if (idx <= 0) return;
    final max = _scroll.position.maxScrollExtent;
    final target = (idx * _tileStride - 24).clamp(0.0, max);
    if (animate) {
      _scroll.animateTo(target,
          duration: AppTokens.motionBase, curve: Curves.easeOutCubic);
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Text(
            tr(context, 'layoutTitle'),
            style: TextStyle(
              fontSize: AppTokens.fontBody, fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            itemCount: widget.templates.length,
            separatorBuilder: (_, _) => const SizedBox(width: 9),
            itemBuilder: (_, i) {
              final t = widget.templates[i];
              return LayoutTile(
                template: t,
                active: t.id == widget.activeId,
                locked: widget.lockedTemplateIds.contains(t.id),
                onTap: () => widget.onPick(t),
              );
            },
          ),
        ),
      ],
    );
  }
}
