import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/billing_settings.dart';
import '../../data/models/energy_saving_recommendation.dart';
import '../../data/repositories/appliance_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/consumption_history_repository.dart';
import '../../data/repositories/energy_saving_repository.dart';
import '../../data/repositories/meter_reading_repository.dart';
import '../../data/repositories/tariff_repository.dart';
import '../../data/services/forecast_engine.dart';
import '../../data/services/smart_savings_engine.dart';
import 'dashboard_data.dart';
import 'widgets/dashboard_summary_card.dart';
import 'widgets/monthly_consumption_chart.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onNavigate,
  });

  final ValueChanged<int>? onNavigate;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  bool _started = false;
  Object? _error;
  DashboardData? _data;
  List<EnergySavingRecommendation> _recommendations = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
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
      final now = DateTime.now();
      final appliances = await ApplianceRepository(database).getAllAppliances();
      final readings = await MeterReadingRepository(database).getAllReadings();
      final history = await ConsumptionHistoryRepository(database).getAll();
      final tariffs = await TariffRepository(database).getTariffs();
      final bills = await BillRepository(database).getBills();
      final savedRecommendations =
          await EnergySavingRepository(database).getAll();
      final generatedRecommendations = const SmartSavingsEngine().generate(
        now: now,
        appliances: appliances,
        readings: readings,
        tariffs: tariffs,
        settings: controller.state?.settings ?? const BillingSettings(),
      );
      final savedById = {
        for (final item in savedRecommendations) item.id: item,
      };
      final recommendations = generatedRecommendations
          .map((item) {
            final saved = savedById[item.id];
            return saved == null
                ? item
                : item.copyWith(
                    isCompleted: saved.isCompleted,
                    isDismissed: saved.isDismissed,
                  );
          })
          .where((item) => !item.isDismissed)
          .take(3)
          .toList();
      if (!mounted) return;
      setState(() {
        _data = DashboardDataBuilder.build(
          now: now,
          appliances: appliances,
          readings: readings,
          history: history,
          tariffs: tariffs,
          bills: bills,
          settings: controller.state?.settings ?? const BillingSettings(),
        );
        _recommendations = recommendations;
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

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('PowerPlan'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () {
              ThemeModeScope.of(context).value =
                  theme.brightness == Brightness.light
                      ? ThemeMode.dark
                      : ThemeMode.light;
            },
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => widget.onNavigate?.call(7),
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(context),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 180),
          Column(
            children: [
              Icon(Icons.error_outline,
                  size: 44, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 12),
              const Text(
                'Dashboard data could not be loaded.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ],
      );
    }

    final data = _data;
    if (data == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final now = DateTime.now();
    final forecastKwh = data.forecast.currentMonthForecastKwh;
    final previousKwh = data.forecast.previousMonthKwh;
    final difference = forecastKwh == null || previousKwh == null
        ? null
        : forecastKwh - previousKwh;
    final differenceColor = (difference ?? 0) <= 0
        ? AppTheme.statusOf(context).safe
        : AppTheme.statusOf(context).warning;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 850;
        final summaryColumns = constraints.maxWidth >= 1050
            ? 4
            : constraints.maxWidth >= 650
                ? 2
                : 1;
        final summaryCards = <Widget>[
          DashboardSummaryCard(
            label: 'Forecast usage',
            value: forecastKwh == null
                ? 'Not available'
                : Formatters.kwh(forecastKwh),
            subtitle: data.currentKwh > 0
                ? '${Formatters.kwh(data.currentKwh)} recorded so far'
                : 'Add a current-month meter reading',
            icon: Icons.bolt_outlined,
          ),
          DashboardSummaryCard(
            label: 'Predicted bill',
            value: data.forecast.currentMonthBill == null
                ? 'Not available'
                : Formatters.currency(data.forecast.currentMonthBill!),
            subtitle: data.forecast.currentMonthBill == null
                ? 'A valid tariff is required'
                : data.forecast.tariffWarning ??
                    'Forecast · not an actual bill',
            icon: Icons.receipt_long_outlined,
            valueColor: theme.colorScheme.primary,
          ),
          DashboardSummaryCard(
            label: 'Previous month',
            value: previousKwh == null
                ? 'Not available'
                : Formatters.kwh(previousKwh),
            subtitle: 'Completed meter data',
            icon: Icons.calendar_month_outlined,
          ),
          DashboardSummaryCard(
            label: 'Consumption trend',
            value: difference == null
                ? 'Not available'
                : '${difference >= 0 ? '+' : ''}${Formatters.kwh(difference)}',
            subtitle: _trendLabel(data.forecast.trend),
            icon: _trendIcon(data.forecast.trend),
            valueColor: differenceColor,
          ),
        ];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Text(
              _greeting,
              style: theme.textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              Formatters.date(now),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: summaryColumns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 168,
              ),
              itemCount: summaryCards.length,
              itemBuilder: (context, index) => summaryCards[index],
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
            ),
            const SizedBox(height: 16),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: _consumptionChartCard(context, data),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: _billCard(context, data),
                  ),
                ],
              )
            else ...[
              _consumptionChartCard(context, data),
              const SizedBox(height: 12),
              _billCard(context, data),
            ],
            const SizedBox(height: 12),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _applianceCard(context, data)),
                  const SizedBox(width: 12),
                  Expanded(child: _recommendationsCard(context)),
                ],
              )
            else ...[
              _applianceCard(context, data),
              const SizedBox(height: 12),
              _recommendationsCard(context),
            ],
            const SizedBox(height: 12),
            _quickActionsCard(context),
          ],
        );
      },
    );
  }

  Widget _consumptionChartCard(
    BuildContext context,
    DashboardData data,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Consumption',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'kWh • Completed history and current forecast',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 8),
            MonthlyConsumptionChart(data: data.monthlyConsumption),
          ],
        ),
      ),
    );
  }

  Widget _billCard(BuildContext context, DashboardData data) {
    final theme = Theme.of(context);
    final bill = data.actualBill;
    final forecast = data.forecast;
    final periodEnd = DateTime(
      forecast.currentMonth.year,
      forecast.currentMonth.month + 1,
      0,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Current Month Forecast',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: bill == null
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    bill == null ? 'Forecast' : 'Forecast + actual',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${Formatters.date(forecast.currentMonth)} – ${Formatters.date(periodEnd)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            _billRow(
              context,
              'Projected usage',
              forecast.currentMonthForecastKwh == null
                  ? 'Not available'
                  : Formatters.kwh(forecast.currentMonthForecastKwh!),
            ),
            if (bill != null)
              _billRow(
                context,
                'Saved actual bill',
                Formatters.currency(bill.actualBillAmount ?? bill.totalBill),
              ),
            const Divider(),
            _billRow(
              context,
              'Predicted total',
              forecast.currentMonthBill == null
                  ? 'Not available'
                  : Formatters.currency(forecast.currentMonthBill!),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => widget.onNavigate?.call(3),
                child: const Text('Open Bill Calculator'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _trendLabel(ConsumptionTrend trend) => switch (trend) {
        ConsumptionTrend.increasing => 'Increasing',
        ConsumptionTrend.decreasing => 'Decreasing',
        ConsumptionTrend.stable => 'Stable',
        ConsumptionTrend.unavailable => 'Not enough history',
      };

  IconData _trendIcon(ConsumptionTrend trend) => switch (trend) {
        ConsumptionTrend.increasing => Icons.trending_up,
        ConsumptionTrend.decreasing => Icons.trending_down,
        ConsumptionTrend.stable => Icons.trending_flat,
        ConsumptionTrend.unavailable => Icons.show_chart,
      };

  Widget _billRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: Theme.of(context).textTheme.titleSmall),
        ],
      ),
    );
  }

  Widget _applianceCard(BuildContext context, DashboardData data) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Appliance Consumption',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (data.registeredApplianceCount == 0)
              const Text(
                  'No appliances registered. Add appliances to estimate your consumption.')
            else ...[
              Text('${data.registeredApplianceCount} registered appliances'),
              const SizedBox(height: 6),
              Text(
                '${Formatters.kwh(data.applianceEstimateKwh)} estimated monthly',
              ),
              if (data.highestAppliance != null)
                Text(
                  'Highest: ${data.highestAppliance!.name}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => widget.onNavigate?.call(1),
              icon: const Icon(Icons.bolt_outlined),
              label: const Text('Manage Appliances'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recommendationsCard(BuildContext context) {
    final theme = Theme.of(context);
    final recommendations =
        _recommendations.where((item) => !item.isCompleted).take(3).toList();
    final items = recommendations.isEmpty
        ? const [
            'Reduce unnecessary AC and heater usage',
            'Switch off unused appliances',
            'Monitor high-consumption appliances',
          ]
        : recommendations.map((item) => item.title).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Energy-Saving Tips',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...items.take(3).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.eco_outlined,
                            size: 18, color: theme.colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item)),
                      ],
                    ),
                  ),
                ),
            TextButton(
              onPressed: () => widget.onNavigate?.call(5),
              child: const Text('Open Energy Saving'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickActionsCard(BuildContext context) {
    final actions = <(String, IconData, int)>[
      ('Add Appliance', Icons.add, 1),
      ('Add Meter Reading', Icons.speed_outlined, 2),
      ('Calculate Bill', Icons.calculate_outlined, 3),
      ('View Reports', Icons.description_outlined, 6),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: actions
                  .map(
                    (action) => ActionChip(
                      avatar: Icon(action.$2, size: 18),
                      label: Text(action.$1),
                      onPressed: () => widget.onNavigate?.call(action.$3),
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}
