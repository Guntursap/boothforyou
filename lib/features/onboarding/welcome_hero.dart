import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Hero welcome: ilustrasi brand transparan (webp alpha) + animasi masuk
/// (fade + scale) + melayang pelan terus-menerus (idle float).
///
/// Gambar masuk sebagai [ImageProvider] dan ukuran dikontrol dari luar
/// via [width], sesuai kontrak reusability.
class WelcomeHero extends StatefulWidget {
  const WelcomeHero({
    super.key,
    this.width = 320,
    this.image = const AssetImage('assets/brand/welcome_hero.webp'),
  });

  final double width;
  final ImageProvider image;

  @override
  State<WelcomeHero> createState() => _WelcomeHeroState();
}

class _WelcomeHeroState extends State<WelcomeHero>
    with TickerProviderStateMixin {
  late final AnimationController _in;
  late final AnimationController _bob;

  @override
  void initState() {
    super.initState();
    _in = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();
  }

  @override
  void dispose() {
    _in.dispose();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _in, curve: Curves.easeOut),
      child: ScaleTransition(
        scale: Tween<double>(
          begin: 0.94,
          end: 1.0,
        ).animate(CurvedAnimation(parent: _in, curve: Curves.easeOut)),
        child: AnimatedBuilder(
          animation: _bob,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, math.sin(_bob.value * 2 * math.pi) * 8),
            child: child,
          ),
          child: Image(
            image: widget.image,
            width: widget.width,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
