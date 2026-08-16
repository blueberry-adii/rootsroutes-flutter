import 'package:flutter/material.dart';

import '../../data/models/itinerary.dart';
import '../theme/app_theme.dart';

class SafetyPill extends StatelessWidget {
  final SafetyIndicator level;
  const SafetyPill({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    final rr = context.rr;
    Color color;
    IconData icon;
    switch (level) {
      case SafetyIndicator.high:
        color = rr.safe;
        icon = Icons.verified_user_outlined;
        break;
      case SafetyIndicator.moderate:
        color = rr.caution;
        icon = Icons.shield_outlined;
        break;
      case SafetyIndicator.caution:
        color = rr.risk;
        icon = Icons.warning_amber_outlined;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 4),
          Text(
            'Safety · ${level.label}',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
