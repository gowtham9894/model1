import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/services/forecast_engine.dart';

/// Compares completed-period values with forecasts without fabricating data.
class ForecastChart extends StatelessWidget {
  const ForecastChart({
    super.key,
    required this.historical,
    required this.forecast,
    required this.isCurrency,
  });

  final List<ForecastChartPoint> historical;
  final List<ForecastChartPoint> forecast;
  final bool isCurrency;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final points = [...historical, ...forecast]
      ..sort((a, b) => a.month.compareTo(b.month));
    if (points.isEmpty) {
      return SizedBox(
        height: 176,
        child: Center(
          child: Text(
            isCurrency
                ? 'Saved bills and bill forecasts will appear here.'
                : 'Completed meter history and forecasts will appear here.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final maximum = points
        .map((point) => point.value)
        .fold<double>(0, (a, b) => a > b ? a : b);
    final barColor = theme.colorScheme.secondary;
    final forecastColor = theme.colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          children: [
            _Legend(color: barColor, label: 'Saved / historical'),
            _Legend(color: forecastColor, label: 'Forecast', outlined: true),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 190,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final minWidth = points.length * 72.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: constraints.maxWidth > minWidth
                        ? constraints.maxWidth
                        : minWidth,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: points.map((point) {
                      final height =
                          maximum == 0 ? 0.0 : point.value / maximum * 112;
                      final color = point.isForecast ? forecastColor : barColor;
                      final tooltip =
                          '${_monthLabel(point.month)} · ${point.source}: '
                          '${_fullValue(point.value)}';
                      return Expanded(
                        child: Tooltip(
                          message: tooltip,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  _compactValue(point.value),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall,
                                ),
                                const SizedBox(height: 5),
                                Container(
                                  height: height,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: point.isForecast
                                        ? color.withValues(alpha: 0.2)
                                        : color,
                                    borderRadius: BorderRadius.circular(7),
                                    border: point.isForecast
                                        ? Border.all(color: color, width: 2)
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  _monthLabel(point.month),
                                  maxLines: 1,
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
              );
            },
          ),
        ),
      ],
    );
  }

  String _fullValue(double value) =>
      isCurrency ? Formatters.currency(value) : Formatters.kwh(value);

  String _compactValue(double value) {
    if (isCurrency) {
      if (value >= 10000) return '₹${(value / 1000).toStringAsFixed(0)}k';
      return '₹${value.toStringAsFixed(0)}';
    }
    return value >= 10000
        ? '${(value / 1000).toStringAsFixed(0)}k'
        : value.toStringAsFixed(0);
  }

  String _monthLabel(DateTime month) {
    const names = [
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
    return '${names[month.month - 1]} ${month.year % 100}';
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
  Widget build(BuildContext context) {
    return Row(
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
}
