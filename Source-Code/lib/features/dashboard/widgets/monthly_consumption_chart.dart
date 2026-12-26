import 'package:flutter/material.dart';

import '../dashboard_data.dart';

class MonthlyConsumptionChart extends StatelessWidget {
  const MonthlyConsumptionChart({
    super.key,
    required this.data,
  });

  final List<MonthlyConsumption> data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (data.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.show_chart, size: 38),
              SizedBox(height: 8),
              Text('Add a meter reading to see consumption trends'),
            ],
          ),
        ),
      );
    }

    final maximum = data.fold<double>(
      0,
      (value, item) => item.kwh > value ? item.kwh : value,
    );
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          children: [
            _Legend(color: theme.colorScheme.secondary, label: 'Historical'),
            _Legend(
              color: theme.colorScheme.primary,
              label: 'Forecast',
              outlined: true,
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: data.map((item) {
              final height = maximum == 0 ? 0.0 : item.kwh / maximum * 150;
              final color = item.isForecast
                  ? theme.colorScheme.primary
                  : theme.colorScheme.secondary;
              return Expanded(
                child: Tooltip(
                  message: '${months[item.month.month - 1]} '
                      '${item.month.year} · ${item.isForecast ? 'Forecast' : 'Historical'}: '
                      '${item.kwh.toStringAsFixed(1)} kWh',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          item.kwh.toStringAsFixed(0),
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(height: 5),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: double.infinity,
                          height: height,
                          decoration: BoxDecoration(
                            color: item.isForecast
                                ? color.withValues(alpha: 0.2)
                                : color,
                            borderRadius: BorderRadius.circular(8),
                            border: item.isForecast
                                ? Border.all(color: color, width: 2)
                                : null,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          months[item.month.month - 1],
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.outlined = false,
  });

  final Color color;
  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: outlined ? color.withValues(alpha: 0.2) : color,
              borderRadius: BorderRadius.circular(3),
              border: outlined ? Border.all(color: color, width: 1.5) : null,
            ),
          ),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      );
}
