import 'package:material_ui/material_ui.dart';

import '../../../data/models/export_preset.dart';
import '../../../l10n/strings.dart';
import 'export_option_cards.dart';

/// Grid 2x2 pilihan ukuran export; subjudul px mengikuti preset.
class ExportSizeGrid extends StatelessWidget {
  final String sizeId;
  final int canvasLongest;
  final ValueChanged<String> onSize;

  const ExportSizeGrid({
    super.key,
    required this.sizeId,
    required this.canvasLongest,
    required this.onSize,
  });

  int _edge(String id) => ExportPreset.resolve(id).edgeFor(canvasLongest);

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.2,
      children: [
        ExportSizeCard(
          title: tr(context, 'sizeMedsos'),
          sub: '${_edge('medsos')} px',
          selected: sizeId == 'medsos',
          onTap: () => onSize('medsos'),
        ),
        ExportSizeCard(
          title: tr(context, 'sizeFull'),
          sub: '${_edge('full')} px',
          selected: sizeId == 'full',
          onTap: () => onSize('full'),
        ),
        ExportSizeCard(
          title: tr(context, 'sizeStrip'),
          sub: tr(context, 'sizeStripSub'),
          selected: sizeId == 'strip',
          onTap: () => onSize('strip'),
        ),
        ExportSizeCard(
          title: tr(context, 'sizePhoto'),
          sub: tr(context, 'sizePhotoSub'),
          selected: sizeId == 'photo',
          onTap: () => onSize('photo'),
        ),
        ExportSizeCard(
          title: tr(context, 'sizeStory'),
          sub: '${_edge('story')} px',
          selected: sizeId == 'story',
          onTap: () => onSize('story'),
        ),
        ExportSizeCard(
          title: tr(context, 'sizeLight'),
          sub: '${_edge('light')} px',
          selected: sizeId == 'light',
          onTap: () => onSize('light'),
        ),
      ],
    );
  }
}
