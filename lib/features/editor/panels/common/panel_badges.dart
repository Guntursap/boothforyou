import 'package:flutter/material.dart';

/// Compact PRO marker for panel minis.
class ProBadge extends StatelessWidget {
  const ProBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFA8A25E),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'PRO',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }
}

/// Green "new" star for fresh skins.
class NewStarBadge extends StatelessWidget {
  const NewStarBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: Color(0xFF8BC34A),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.star, size: 14, color: Colors.black),
    );
  }
}
