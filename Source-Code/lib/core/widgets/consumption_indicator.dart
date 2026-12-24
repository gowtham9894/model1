import 'package:flutter/material.dart';

class ConsumptionIndicator extends StatelessWidget {
  const ConsumptionIndicator({
    super.key,
    required this.value,
    required this.label,
    this.maximum = 1,
  });

  final double value;
  final double maximum;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = maximum <= 0
        ? 0.0
        : (value / maximum).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: theme.textTheme.labelLarge),
            Text('${(progress * 100).round()}%',
                style: theme.textTheme.labelMedium),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}
