import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Standard rounded card used across the app. Colors flow from the active
/// theme so light/dark mode Just Works.
class RRCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;
  final BorderRadiusGeometry? borderRadius;
  final Border? border;

  const RRCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
    this.borderRadius,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? BorderRadius.circular(20);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color ?? scheme.surface,
      borderRadius: radius,
      child: InkWell(
        borderRadius:
            radius is BorderRadius ? radius : BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: border ?? Border.all(color: context.rr.divider),
          ),
          child: child,
        ),
      ),
    );
  }
}
