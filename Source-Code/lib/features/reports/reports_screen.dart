import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../app.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/billing_settings.dart';
import '../../data/repositories/appliance_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/consumption_history_repository.dart';
import '../../data/repositories/meter_reading_repository.dart';
import '../../data/repositories/tariff_repository.dart';
import 'export_file.dart';
import 'report_export_service.dart';
import 'report_models.dart';
import 'report_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  bool _loading = true;
  Object? _error;
  ReportsAnalytics? _analytics;
  ReportPeriod _period = ReportPeriod.last6Months;
  late DateTime _customStart;
  late DateTime _customEnd;
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _customStart = DateTime(now.year, now.month - 5, 1);
    _customEnd = DateTime(now.year, now.month + 1, 0);
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _analytics == null && _error == null) _load();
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
      final bills = await BillRepository(database).getBills();
      final tariffs = await TariffRepository(database).getTariffs();
      final range = _range(now);
      final analytics = const ReportService().build(
        now: now,
        periodStart: range.$1,
        periodEnd: range.$2,
        appliances: appliances,
        readings: readings,
        history: history,
        bills: bills,
        tariffs: tariffs,
        settings: controller.state?.settings ?? const BillingSettings(),
      );
      if (!mounted) return;
      setState(() {
        _analytics = analytics;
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

  (DateTime, DateTime) _range(DateTime now) => switch (_period) {
        ReportPeriod.last6Months => (
            DateTime(now.year, now.month - 5, 1),
            DateTime(now.year, now.month + 1, 0)
          ),
        ReportPeriod.last12Months => (
            DateTime(now.year, now.month - 11, 1),
            DateTime(now.year, now.month + 1, 0)
          ),
        ReportPeriod.currentYear => (
            DateTime(now.year, 1, 1),
            DateTime(now.year, 12, 31)
          ),
        ReportPeriod.custom => (_customStart, _customEnd),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Consumption'),
            Tab(text: 'Bills'),
            Tab(text: 'Appliances'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            onPressed: _analytics == null ? null : _exportCsv,
            icon: const Icon(Icons.table_view_outlined),
          ),
          IconButton(
            tooltip: 'Export PDF',
            onPressed: _analytics == null ? null : _exportPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView(context)
              : Column(
                  children: [
                    _filters(context),
                    Expanded(
                      child: TabBarView(
                        controller: _tabs,
                        children: [
                          _overview(context),
                          _consumption(context),
                          _bills(context),
                          _appliances(context),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _errorView(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 44, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          const Text('Reports could not be loaded'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilterChip(
            label: const Text('Last 6 months'),
            selected: _period == ReportPeriod.last6Months,
            onSelected: (_) => _selectPeriod(ReportPeriod.last6Months),
          ),
          FilterChip(
            label: const Text('Last 12 months'),
            selected: _period == ReportPeriod.last12Months,
            onSelected: (_) => _selectPeriod(ReportPeriod.last12Months),
          ),
          FilterChip(
            label: const Text('Current year'),
            selected: _period == ReportPeriod.currentYear,
            onSelected: (_) => _selectPeriod(ReportPeriod.currentYear),
          ),
          FilterChip(
            label: const Text('Custom'),
            selected: _period == ReportPeriod.custom,
            onSelected: (_) => _pickCustomRange(),
          ),
          if (_period == ReportPeriod.custom && _analytics != null)
            Text(
              '${Formatters.date(_analytics!.periodStart)} – '
              '${Formatters.date(_analytics!.periodEnd)}',
              style: theme.textTheme.labelMedium,
            ),
        ],
      ),
    );
  }

  void _selectPeriod(ReportPeriod period) {
    setState(() => _period = period);
    _load();
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final first = await showDatePicker(
      context: context,
      initialDate: _customStart,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Start date',
    );
    if (first == null || !mounted) return;
    final last = await showDatePicker(
      context: context,
      initialDate: _customEnd.isBefore(first) ? first : _customEnd,
      firstDate: first,
      lastDate: now,
      helpText: 'End date',
    );
    if (last == null || !mounted) return;
    setState(() {
      _customStart = first;
      _customEnd = last;
      _period = ReportPeriod.custom;
    });
    await _load();
  }

  Future<void> _exportCsv() async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      final csv = const ReportExportService().generateCsv(analytics);
      final fileName =
          'powerplan-report-${_dateFilePart(analytics.periodStart)}-'
          '${_dateFilePart(analytics.periodEnd)}.csv';
      final result = await downloadCsvFile(csv, fileName);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSV export failed: $error')),
      );
    }
  }

  Future<void> _exportPdf() async {
    final analytics = _analytics;
    if (analytics == null) return;
    try {
      final bytes = await const ReportExportService().generatePdf(analytics);
      await Printing.layoutPdf(
        name: 'powerplan-report-${_dateFilePart(analytics.periodStart)}-'
            '${_dateFilePart(analytics.periodEnd)}.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF export failed: $error')),
      );
    }
  }

  Widget _overview(BuildContext context) {
    final analytics = _analytics!;
    final summary = analytics.summary;
    final cards = [
      (
        'Actual consumption',
        Formatters.kwh(summary.totalConsumption),
        Icons.bolt_outlined
      ),
      (
        'Average monthly',
        summary.averageConsumption == null
            ? 'No data'
            : Formatters.kwh(summary.averageConsumption!),
        Icons.speed_outlined
      ),
      (
        'Average bill',
        summary.averageBill == null
            ? 'No data'
            : Formatters.currency(summary.averageBill!),
        Icons.receipt_long_outlined
      ),
      (
        'Highest consumer',
        summary.highestConsumer?.name ?? 'No appliance',
        Icons.trending_up
      ),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 850;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: wide ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: wide ? 1.55 : 1.25,
            children: cards
                .map(
                  (card) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(card.$3,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 8),
                          Text(card.$1,
                              style: Theme.of(context).textTheme.labelMedium),
                          const SizedBox(height: 4),
                          Text(
                            card.$2,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
          _chartCard(
            context,
            'Monthly consumption',
            'Actual meter data · kWh',
            _consumptionChart(context, analytics),
          ),
          const SizedBox(height: 12),
          _chartCard(
            context,
            'Monthly bills',
            'Actual and estimated · ₹',
            _billChart(context, analytics),
          ),
        ],
      ),
    );
  }

  Widget _consumption(BuildContext context) {
    final analytics = _analytics!;
    final summary = analytics.summary;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metric(
                  context,
                  'Average',
                  summary.averageConsumption == null
                      ? 'No data'
                      : Formatters.kwh(summary.averageConsumption!)),
              _metric(
                context,
                'Highest',
                summary.highestConsumptionMonth == null
                    ? 'No data'
                    : _monthLabel(summary.highestConsumptionMonth!),
              ),
              _metric(
                context,
                'Lowest',
                summary.lowestConsumptionMonth == null
                    ? 'No data'
                    : _monthLabel(summary.lowestConsumptionMonth!),
              ),
              _metric(
                context,
                'Month change',
                summary.consumptionChangePercent == null
                    ? 'No data'
                    : '${summary.consumptionChangePercent! >= 0 ? '+' : ''}'
                        '${summary.consumptionChangePercent!.toStringAsFixed(1)}%',
              ),
            ],
          ),
          const SizedBox(height: 12),
          _chartCard(
            context,
            'Actual versus forecast consumption',
            'Actual meter bars and forecast values · kWh',
            _consumptionChart(context, analytics),
          ),
        ],
      ),
    );
  }

  Widget _bills(BuildContext context) {
    final analytics = _analytics!;
    final summary = analytics.summary;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metric(context, 'Bills recorded', '${summary.totalBills}'),
              _metric(
                  context,
                  'Average',
                  summary.averageBill == null
                      ? 'No data'
                      : Formatters.currency(summary.averageBill!)),
              _metric(
                  context,
                  'Highest',
                  summary.highestBill == null
                      ? 'No data'
                      : Formatters.currency(summary.highestBill!)),
              _metric(
                  context,
                  'Lowest',
                  summary.lowestBill == null
                      ? 'No data'
                      : Formatters.currency(summary.lowestBill!)),
              _metric(context, 'Recorded charges',
                  Formatters.currency(summary.totalRecordedCharges)),
            ],
          ),
          const SizedBox(height: 12),
          _chartCard(
            context,
            'Actual versus estimated bills',
            'Saved actual amounts and saved estimates · ₹',
            _billChart(context, analytics),
          ),
        ],
      ),
    );
  }

  Widget _appliances(BuildContext context) {
    final analytics = _analytics!;
    final summary = analytics.summary;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _metric(context, 'Registered', '${summary.registeredAppliances}'),
              _metric(context, 'Active', '${summary.activeAppliances}'),
              _metric(context, 'Highest',
                  summary.highestConsumer?.name ?? 'No appliance'),
              _metric(context, 'Lowest',
                  summary.lowestConsumer?.name ?? 'No appliance'),
            ],
          ),
          const SizedBox(height: 12),
          _chartCard(
            context,
            'Estimated consumption by category',
            'Active appliances only · kWh',
            _categoryChart(context, analytics),
          ),
          const SizedBox(height: 12),
          if (analytics.categories.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No active appliance estimates are available.',
                ),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: analytics.categories
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(item.category.label),
                              ),
                              Text(Formatters.kwh(item.estimatedKwh)),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: theme.textTheme.labelMedium),
              const SizedBox(height: 5),
              Text(
                value,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chartCard(
    BuildContext context,
    String title,
    String subtitle,
    Widget chart,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            chart,
          ],
        ),
      ),
    );
  }

  Widget _consumptionChart(
    BuildContext context,
    ReportsAnalytics analytics,
  ) {
    final values = analytics.consumption
        .map((item) => item.actualKwh ?? item.forecastKwh ?? 0)
        .toList();
    if (values.every((value) => value == 0)) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No consumption data in this period')),
      );
    }
    final maximum = values.fold<double>(
        0, (largest, value) => value > largest ? value : largest);
    final theme = Theme.of(context);
    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: analytics.consumption.map((item) {
          final value = item.actualKwh ?? item.forecastKwh;
          final height =
              (value == null || maximum == 0 ? 0.0 : value / maximum * 150)
                  .toDouble();
          final isForecast = item.actualKwh == null && item.forecastKwh != null;
          return Expanded(
            child: Tooltip(
              message:
                  '${_monthLabel(item.month)} · ${value == null ? 'No data' : Formatters.kwh(value)} '
                  '${isForecast ? '(forecast)' : ''}',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(value == null ? '-' : value.toStringAsFixed(0),
                      style: theme.textTheme.labelSmall),
                  const SizedBox(height: 5),
                  Container(
                    height: height,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isForecast
                          ? theme.colorScheme.primary.withValues(alpha: 0.2)
                          : theme.colorScheme.secondary,
                      borderRadius: BorderRadius.circular(7),
                      border: isForecast
                          ? Border.all(color: theme.colorScheme.primary)
                          : null,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${item.month.month}',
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

  Widget _billChart(BuildContext context, ReportsAnalytics analytics) {
    final hasData = analytics.bills.any(
        (item) => item.actualAmount != null || item.estimatedAmount != null);
    if (!hasData) {
      return const SizedBox(
        height: 180,
        child: Center(child: Text('No bill records in this period')),
      );
    }
    final maximum = analytics.bills.fold<double>(
      0,
      (largest, item) {
        final value = item.actualAmount ?? item.estimatedAmount ?? 0;
        return value > largest ? value : largest;
      },
    );
    final theme = Theme.of(context);
    return SizedBox(
      height: 220,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: analytics.bills.map((item) {
          final actual = item.actualAmount;
          final estimate = item.estimatedAmount;
          final heightActual =
              (actual == null || maximum == 0 ? 0.0 : actual / maximum * 150)
                  .toDouble();
          final heightEstimate = (estimate == null || maximum == 0
                  ? 0.0
                  : estimate / maximum * 150)
              .toDouble();
          return Expanded(
            child: Tooltip(
              message:
                  '${_monthLabel(item.month)} · Actual: ${actual == null ? 'No data' : Formatters.currency(actual)} '
                  'Estimate: ${estimate == null ? 'No data' : Formatters.currency(estimate)}',
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (actual != null)
                        Container(
                          width: 10,
                          height: heightActual,
                          color: theme.colorScheme.secondary,
                        ),
                      if (estimate != null)
                        Container(
                          width: 10,
                          height: heightEstimate,
                          margin: const EdgeInsets.only(left: 3),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.2),
                            border:
                                Border.all(color: theme.colorScheme.primary),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text('${item.month.month}',
                      style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _categoryChart(BuildContext context, ReportsAnalytics analytics) {
    if (analytics.categories.isEmpty) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Text('No appliance estimates for this period'),
        ),
      );
    }
    final maximum = analytics.categories
        .map((item) => item.estimatedKwh)
        .fold<double>(0, (largest, value) => value > largest ? value : largest);
    final theme = Theme.of(context);
    return Column(
      children: analytics.categories.map((item) {
        final ratio =
            (maximum == 0 ? 0.0 : item.estimatedKwh / maximum).toDouble();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(item.category.label)),
                  Text(Formatters.kwh(item.estimatedKwh)),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 10,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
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
    return '${names[month.month - 1]} ${month.year}';
  }

  String _dateFilePart(DateTime date) =>
      '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
}
