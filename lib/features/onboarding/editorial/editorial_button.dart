import 'package:material_ui/material_ui.dart';

import 'editorial_tokens.dart';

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
          backgroundColor: EditorialTokens.orange,
          foregroundColor: EditorialTokens.bg,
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
