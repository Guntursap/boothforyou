import 'package:material_ui/material_ui.dart';


/// Logo + wordmark splash dengan animasi pop-in (logo) dan fade (kata).
class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key, required this.logo, required this.word});

  final Animation<double> logo;
  final Animation<double> word;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: Tween<double>(begin: 0.7, end: 1.0).animate(logo),
            child: FadeTransition(
              opacity: logo,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(40),
                child: Image.asset(
                  'assets/brand/boothforyou_logo_mark.webp',
                  width: 180,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FadeTransition(
            opacity: word,
            child: Text(
              'BoothForYou',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w800,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
