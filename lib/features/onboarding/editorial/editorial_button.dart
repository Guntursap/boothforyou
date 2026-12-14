import 'package:material_ui/material_ui.dart';


/// Tombol pill onboarding: oranye, teks gelap. [wide] dipakai tombol Mulai.
class EditorialButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool wide;

  const EditorialButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: wide ? 220 : null,
      height: 52,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          // Tema app memaksa `minimumSize` selebar layar
          // (`Size(double.infinity, 60)`); di dalam Row itu jadi
          // constraint tak hingga. Override ke intrinsic.
          minimumSize: const Size(0, 52),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 30),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}
