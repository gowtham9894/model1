import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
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
    final hasData = data.any((item) => item.kwh > 0);
    if (!hasData) {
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
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: data.map((item) {
          final height = maximum == 0 ? 0.0 : item.kwh / maximum * 150;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    item.kwh == 0 ? '-' : item.kwh.toStringAsFixed(0),
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 5),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    height: height,
                    decoration: BoxDecoration(
                      color: item.kwh == 0
                          ? theme.colorScheme.surfaceContainerHighest
                          : AppColors.energyGreen,
                      borderRadius: BorderRadius.circular(8),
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
          );
        }).toList(),
      ),
    );
  }
}
