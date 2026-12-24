import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/meter_reading.dart';

/// Trend chart of kWh consumption across logged meter readings.
class UsageTrendChart extends StatelessWidget {
  const UsageTrendChart({
    super.key,
    required this.readings,
  });

  final List<MeterReading> readings;

  @override
  Widget build(BuildContext context) {
    final ordered = [...readings]
      ..sort((a, b) => a.readingDate.compareTo(b.readingDate));
    final recent = ordered.length <= 6
        ? ordered
        : ordered.sublist(ordered.length - 6);
    if (recent.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(child: Text('Add readings to see usage trends')),
      );
    }
    final maximum = recent.fold<double>(
      0,
      (value, reading) =>
          reading.unitsConsumed > value ? reading.unitsConsumed : value,
    );
    final theme = Theme.of(context);
    return SizedBox(
      height: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Usage Trend',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: recent.map((reading) {
                final height =
                    maximum == 0 ? 0.0 : reading.unitsConsumed / maximum * 96;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          reading.unitsConsumed.toStringAsFixed(0),
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          height: height,
                          decoration: BoxDecoration(
                            color: AppColors.energyGreen,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${reading.readingDate.day}/${reading.readingDate.month}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
