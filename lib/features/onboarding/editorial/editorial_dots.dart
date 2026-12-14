import 'package:material_ui/material_ui.dart';


/// Indikator halaman: titik aktif memanjang oranye, sisanya titik abu.
class EditorialDots extends StatelessWidget {
  final int count;
  final int index;

  const EditorialDots({super.key, required this.count, required this.index});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == index ? 22 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == index
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface.withValues(
                      alpha: 0.2,
                    ),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
      ],
    );
  }
}
