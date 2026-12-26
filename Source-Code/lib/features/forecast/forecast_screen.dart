import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/billing_settings.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/consumption_history_repository.dart';
import '../../data/repositories/meter_reading_repository.dart';
import '../../data/repositories/tariff_repository.dart';
import '../../data/services/forecast_engine.dart';
import 'widgets/forecast_chart.dart';

enum _ForecastPeriod { currentMonth, nextMonth, nextThreeMonths }

/// Month-end consumption and bill forecasts based on saved meter history.
class ForecastScreen extends StatefulWidget {
  const ForecastScreen({super.key});

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  bool _loading = true;
  Object? _error;
  ForecastResult? _result;
  _ForecastPeriod _period = _ForecastPeriod.currentMonth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _result == null && _error == null) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final controller = AppControllerScope.of(context);
      final database = controller.database;
      await database.initializeSampleData();
      final readings = await MeterReadingRepository(database).getAllReadings();
      final history = await ConsumptionHistoryRepository(database).getAll();
      final bills = await BillRepository(database).getBills();
      final tariffs = await TariffRepository(database).getTariffs();
      final result = const ForecastEngine().forecast(
        now: DateTime.now(),
        readings: readings,
        consumptionHistory: history,
        bills: bills,
        tariffs: tariffs,
        settings: controller.state?.settings ?? const BillingSettings(),
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Electricity Bill Forecast')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView(context)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _content(context, _result!),
                ),
    );
  }

  Widget _errorView(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 44, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            const Text(
              'Forecast data could not be loaded.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, ForecastResult result) {
    final theme = Theme.of(context);
    final forecast = _forecastPoints(result);
    final billForecast = _billPoints(result);
    final periodKwh = _periodKwh(result);
    final periodBill = _periodBill(result);
    final periodLabel = switch (_period) {
      _ForecastPeriod.currentMonth => 'Predicted this month',
      _ForecastPeriod.nextMonth => 'Predicted next month',
      _ForecastPeriod.nextThreeMonths => 'Next three months',
    };
    final previousMonth =
        DateTime(result.currentMonth.year, result.currentMonth.month - 1);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Text(
          'Plan ahead with a transparent estimate from your meter history.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 560) {
              return DropdownButtonFormField<_ForecastPeriod>(
                initialValue: _period,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Forecast period'),
                items: [
                  const DropdownMenuItem(
                    value: _ForecastPeriod.currentMonth,
                    child: Text('This month'),
                  ),
                  DropdownMenuItem(
                    value: _ForecastPeriod.nextMonth,
                    enabled: result.canForecastNextMonth,
                    child: const Text('Next month'),
                  ),
                  DropdownMenuItem(
                    value: _ForecastPeriod.nextThreeMonths,
                    enabled: result.canForecastNextThreeMonths,
                    child: const Text('Next 3 months'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _period = value);
                },
              );
            }
            return SegmentedButton<_ForecastPeriod>(
              segments: [
                const ButtonSegment(
                  value: _ForecastPeriod.currentMonth,
                  label: Text('This month'),
                  icon: Icon(Icons.today_outlined),
                ),
                ButtonSegment(
                  value: _ForecastPeriod.nextMonth,
                  label: const Text('Next month'),
                  icon: const Icon(Icons.calendar_month_outlined),
                  enabled: result.canForecastNextMonth,
                ),
                ButtonSegment(
                  value: _ForecastPeriod.nextThreeMonths,
                  label: const Text('Next 3 months'),
                  icon: const Icon(Icons.date_range_outlined),
                  enabled: result.canForecastNextThreeMonths,
                ),
              ],
              selected: {_period},
              onSelectionChanged: (selection) {
                setState(() => _period = selection.first);
              },
              showSelectedIcon: false,
            );
          },
        ),
        const SizedBox(height: 16),
        _forecastSummary(
          context,
          result,
          periodLabel,
          periodKwh,
          periodBill,
          previousMonth,
        ),
        const SizedBox(height: 12),
        _availabilityCard(context, result),
        if (result.tariffWarning != null) ...[
          const SizedBox(height: 12),
          _warningCard(context, result.tariffWarning!),
        ],
        if (result.completedHistoryMonths == 0) ...[
          const SizedBox(height: 12),
          _emptyHistoryCard(context),
        ],
        const SizedBox(height: 12),
        _chartCard(
          context,
          title: 'Monthly consumption',
          subtitle: 'Completed periods and projected usage · kWh',
          historical: result.historicalConsumption,
          forecast: forecast,
          isCurrency: false,
        ),
        const SizedBox(height: 12),
        _chartCard(
          context,
          title: 'Electricity bill',
          subtitle: 'Saved bills and projected amounts · ₹',
          historical: result.historicalBills,
          forecast: billForecast,
          isCurrency: true,
        ),
        const SizedBox(height: 12),
        _explanationCard(context, result),
      ],
    );
  }

  Widget _forecastSummary(
    BuildContext context,
    ForecastResult result,
    String periodLabel,
    double? periodKwh,
    double? periodBill,
    DateTime previousMonth,
  ) {
    final cards = [
      _SummaryCard(
        label: periodLabel,
        value: periodKwh == null ? 'Not available' : Formatters.kwh(periodKwh),
        detail: _period == _ForecastPeriod.currentMonth &&
                result.currentMonthObservedKwh != null
            ? '${Formatters.kwh(result.currentMonthObservedKwh!)} recorded so far'
            : 'Based on completed meter history',
        icon: Icons.bolt_outlined,
        accent: Theme.of(context).colorScheme.primary,
      ),
      _SummaryCard(
        label: 'Predicted bill',
        value: periodBill == null
            ? 'Not available'
            : Formatters.currency(periodBill),
        detail: periodBill == null
            ? 'Requires a valid tariff'
            : 'Forecast only · not an actual bill',
        icon: Icons.receipt_long_outlined,
        accent: Theme.of(context).colorScheme.secondary,
      ),
      _SummaryCard(
        label: 'Previous month · ${_monthName(previousMonth)}',
        value: result.previousMonthKwh == null
            ? 'Not available'
            : Formatters.kwh(result.previousMonthKwh!),
        detail: result.previousMonthBill == null
            ? 'No saved bill'
            : '${result.previousMonthBillSource == 'estimate' ? 'Saved estimate' : 'Saved bill'} · '
                '${Formatters.currency(result.previousMonthBill!)}',
        icon: Icons.history_outlined,
        accent: Theme.of(context).colorScheme.secondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        return GridView.count(
          crossAxisCount: columns,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: columns == 1 ? 3.3 : 1.55,
          children: cards,
        );
      },
    );
  }

  Widget _availabilityCard(BuildContext context, ForecastResult result) {
    final theme = Theme.of(context);
    final confidence = _confidenceLabel(result.confidence);
    final trend = _trendLabel(result.trend);
    final icon = switch (result.trend) {
      ConsumptionTrend.increasing => Icons.trending_up,
      ConsumptionTrend.decreasing => Icons.trending_down,
      ConsumptionTrend.stable => Icons.trending_flat,
      ConsumptionTrend.unavailable => Icons.show_chart,
    };
    final color = switch (result.confidence) {
      ForecastConfidence.high => theme.colorScheme.primary,
      ForecastConfidence.moderate => theme.colorScheme.secondary,
      ForecastConfidence.low => theme.colorScheme.tertiary,
      ForecastConfidence.insufficient => theme.colorScheme.onSurfaceVariant,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 12,
          spacing: 16,
          children: [
            _StatusItem(
              icon: Icons.analytics_outlined,
              title: 'Data availability',
              value: '$confidence · ${result.completedHistoryMonths} '
                  'completed month${result.completedHistoryMonths == 1 ? '' : 's'}',
              color: color,
            ),
            _StatusItem(
              icon: icon,
              title: 'Consumption trend',
              value: trend,
              color: theme.colorScheme.secondary,
            ),
            if (result.currentMonthObservedDays > 0)
              _StatusItem(
                icon: Icons.speed_outlined,
                title: 'Latest current-month data',
                value: result.currentMonthObservedThrough == null
                    ? '${result.currentMonthObservedDays} observed days'
                    : 'Through ${Formatters.date(result.currentMonthObservedThrough!)}',
                color: theme.colorScheme.primary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _warningCard(BuildContext context, String message) {
    final color = Theme.of(context).colorScheme.error;
    return Card(
      color: color.withValues(alpha: 0.08),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_outlined, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Widget _emptyHistoryCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.show_chart, color: theme.colorScheme.secondary),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Completed meter history is not available yet. Add meter '
                'readings to build a reliable trend. Appliance estimates are '
                'kept separate and are never used as actual meter data.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chartCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<ForecastChartPoint> historical,
    required List<ForecastChartPoint> forecast,
    required bool isCurrency,
  }) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ForecastChart(
              historical: historical.length <= 6
                  ? historical
                  : historical.sublist(historical.length - 6),
              forecast: forecast,
              isCurrency: isCurrency,
            ),
          ],
        ),
      ),
    );
  }

  Widget _explanationCard(BuildContext context, ForecastResult result) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How this forecast was calculated',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...result.explanation.map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        size: 18, color: theme.colorScheme.secondary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(line)),
                  ],
                ),
              ),
            ),
            const Divider(),
            Text(
              'Future months use the average of up to three recent completed '
              'billing months. The bill estimate uses your current tariff, fixed '
              'charge, and configured tax; no unconfigured extra charges are assumed.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ForecastChartPoint> _forecastPoints(ForecastResult result) {
    if (_period == _ForecastPeriod.currentMonth) {
      return result.forecastConsumption
          .where((point) => point.month == result.currentMonth)
          .toList();
    }
    if (_period == _ForecastPeriod.nextMonth) {
      return result.forecastConsumption
          .where((point) =>
              point.month == result.currentMonth ||
              point.month ==
                  DateTime(
                      result.currentMonth.year, result.currentMonth.month + 1))
          .toList();
    }
    return result.forecastConsumption;
  }

  List<ForecastChartPoint> _billPoints(ForecastResult result) {
    if (_period == _ForecastPeriod.currentMonth) {
      return result.forecastBills
          .where((point) => point.month == result.currentMonth)
          .toList();
    }
    if (_period == _ForecastPeriod.nextMonth) {
      return result.forecastBills
          .where((point) =>
              point.month == result.currentMonth ||
              point.month ==
                  DateTime(
                      result.currentMonth.year, result.currentMonth.month + 1))
          .toList();
    }
    return result.forecastBills;
  }

  double? _periodKwh(ForecastResult result) => switch (_period) {
        _ForecastPeriod.currentMonth => result.currentMonthForecastKwh,
        _ForecastPeriod.nextMonth => result.nextMonthKwh,
        _ForecastPeriod.nextThreeMonths => result.nextThreeMonthsKwh,
      };

  double? _periodBill(ForecastResult result) => switch (_period) {
        _ForecastPeriod.currentMonth => result.currentMonthBill,
        _ForecastPeriod.nextMonth => result.nextMonthBill,
        _ForecastPeriod.nextThreeMonths => result.nextThreeMonthsBill,
      };

  String _confidenceLabel(ForecastConfidence confidence) =>
      switch (confidence) {
        ForecastConfidence.insufficient => 'Insufficient data',
        ForecastConfidence.low => 'Low confidence',
        ForecastConfidence.moderate => 'Moderate confidence',
        ForecastConfidence.high => 'Higher confidence',
      };

  String _trendLabel(ConsumptionTrend trend) => switch (trend) {
        ConsumptionTrend.increasing => 'Increasing',
        ConsumptionTrend.decreasing => 'Decreasing',
        ConsumptionTrend.stable => 'Stable',
        ConsumptionTrend.unavailable => 'Not enough history',
      };

  String _monthName(DateTime date) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[date.month - 1];
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(label, style: theme.textTheme.labelLarge),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusItem extends StatelessWidget {
  const _StatusItem({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 165, maxWidth: 285),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(value, style: theme.textTheme.titleSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
