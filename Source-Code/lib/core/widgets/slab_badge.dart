import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Status tone for a slab badge.
enum SlabTone { safe, warning, danger, neutral }

/// Pill badge displaying the active tariff slab tier and its risk tone.
class SlabBadge extends StatelessWidget {
  const SlabBadge({
    super.key,
    required this.label,
    this.tone = SlabTone.neutral,
    this.icon,
  });

  final String label;
  final SlabTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.statusOf(context);
    final color = switch (tone) {
      SlabTone.safe => colors.safe,
      SlabTone.warning => colors.warning,
      SlabTone.danger => colors.danger,
      SlabTone.neutral => Theme.of(context).colorScheme.primary,
    };
    final surface = color.withValues(alpha: 0.13);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
