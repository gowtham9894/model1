import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../data/models/meter_reading.dart';
import '../../data/repositories/meter_reading_repository.dart';
import 'meter_reading_metrics.dart';
import 'widgets/meter_reading_sheet.dart';
import 'widgets/usage_trend_chart.dart';

class MetersScreen extends StatefulWidget {
  const MetersScreen({super.key});

  @override
  State<MetersScreen> createState() => _MetersScreenState();
}

class _MetersScreenState extends State<MetersScreen> {
  bool _loading = true;
  Object? _error;
  List<MeterReading> _readings = const [];
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _readings.isEmpty && _error == null) {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final database = AppControllerScope.of(context).database;
      final readings =
          await MeterReadingRepository(database).getAllReadings();
      if (!mounted) return;
      setState(() {
        _readings = readings;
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

  List<MeterReading> get _filtered =>
      MeterReadingMetrics.filterByDate(_readings, _startDate, _endDate);

  Future<void> _openForm([MeterReading? reading]) async {
    final previous = reading == null
        ? (_readings.isEmpty ? 0.0 : _readings.first.currentReading)
        : reading.previousReading;
    final result = await showModalBottomSheet<MeterReading>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => MeterReadingSheet(
        reading: reading,
        previousReading: previous,
      ),
    );
    if (result == null || !mounted) return;

    final repository =
        MeterReadingRepository(AppControllerScope.of(context).database);
    try {
      if (reading == null) {
        await repository.addReading(result);
      } else {
        await repository.updateReading(result);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(reading == null ? 'Meter reading saved' : 'Reading updated'),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save reading: $error')),
      );
    }
  }

  Future<void> _delete(MeterReading reading) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete meter reading?',
      message:
          'Remove this reading permanently? Subsequent reading differences will be recalculated.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;
    try {
      await MeterReadingRepository(
        AppControllerScope.of(context).database,
      ).deleteReading(reading.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Meter reading deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete reading: $error')),
      );
    }
  }

  Future<void> _pickFilter(bool start) async {
    final initial = start
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? DateTime.now());
    final result = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (result == null) return;
    setState(() {
      if (start) {
        _startDate = result;
      } else {
        _endDate = result;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meter Readings'),
        actions: [
          IconButton(
            tooltip: 'Clear date filter',
            onPressed: _startDate == null && _endDate == null
                ? null
                : () => setState(() {
                      _startDate = null;
                      _endDate = null;
                    }),
            icon: const Icon(Icons.filter_alt_off_outlined),
          ),
          IconButton(
            tooltip: 'Add meter reading',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Reading'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline,
                            size: 44,
                            color: theme.colorScheme.error),
                        const SizedBox(height: 12),
                        const Text(
                          'Meter readings could not be loaded.',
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
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 850;
                      final latest = _readings.isEmpty ? null : _readings.first;
                      final previous = _readings.length > 1
                          ? _readings[1]
                          : null;
                      final filtered = _filtered;

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        children: [
                          if (latest == null)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 48),
                                child: Column(
                                  children: [
                                    Icon(Icons.speed_outlined, size: 44),
                                    SizedBox(height: 10),
                                    Text('No meter readings yet'),
                                    SizedBox(height: 4),
                                    Text(
                                      'Add your first reading with an explicit previous/baseline reading.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: wide
                                    ? Row(
                                        children: [
                                          Expanded(
                                            child: _summaryColumn(
                                              context,
                                              'Latest reading',
                                              Formatters.kwh(
                                                  latest.currentReading),
                                              Formatters.date(
                                                  latest.readingDate),
                                            ),
                                          ),
                                          Expanded(
                                            child: _summaryColumn(
                                              context,
                                              'Previous reading',
                                              previous == null
                                                  ? Formatters.kwh(
                                                      latest.previousReading)
                                                  : Formatters.kwh(previous
                                                      .currentReading),
                                              previous == null
                                                  ? 'Baseline'
                                                  : Formatters.date(
                                                      previous.readingDate),
                                            ),
                                          ),
                                          Expanded(
                                            child: _summaryColumn(
                                              context,
                                              'Units consumed',
                                              Formatters.kwh(
                                                  latest.unitsConsumed),
                                              latest.isMeterReset
                                                  ? 'Meter rollover/reset'
                                                  : 'Current billing period',
                                            ),
                                          ),
                                        ],
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _summaryColumn(
                                            context,
                                            'Latest reading',
                                            Formatters.kwh(
                                                latest.currentReading),
                                            Formatters.date(latest.readingDate),
                                          ),
                                          const Divider(),
                                          _summaryColumn(
                                            context,
                                            'Previous reading',
                                            previous == null
                                                ? Formatters.kwh(
                                                    latest.previousReading)
                                                : Formatters.kwh(
                                                    previous.currentReading),
                                            previous == null
                                                ? 'Baseline'
                                                : Formatters.date(
                                                    previous.readingDate),
                                          ),
                                          const Divider(),
                                          _summaryColumn(
                                            context,
                                            'Units consumed',
                                            Formatters.kwh(
                                                latest.unitsConsumed),
                                            latest.isMeterReset
                                                ? 'Meter rollover/reset'
                                                : 'Current billing period',
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: UsageTrendChart(readings: _readings),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ActionChip(
                                avatar: const Icon(Icons.date_range, size: 18),
                                label: Text(_startDate == null
                                    ? 'Start date'
                                    : Formatters.shortDate(_startDate!)),
                                onPressed: () => _pickFilter(true),
                              ),
                              ActionChip(
                                avatar: const Icon(Icons.event, size: 18),
                                label: Text(_endDate == null
                                    ? 'End date'
                                    : Formatters.shortDate(_endDate!)),
                                onPressed: () => _pickFilter(false),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Reading History',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          if (filtered.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No readings match this date range.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          else
                            ...filtered.map(
                              (reading) => Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        theme.colorScheme.primaryContainer,
                                    child: Icon(
                                      reading.isMeterReset
                                          ? Icons.restart_alt
                                          : Icons.speed_outlined,
                                      color: theme.colorScheme
                                          .onPrimaryContainer,
                                    ),
                                  ),
                                  title: Text(
                                    '${Formatters.kwh(reading.unitsConsumed)} consumed',
                                  ),
                                  subtitle: Text(
                                    '${Formatters.kwh(reading.previousReading)} → ${Formatters.kwh(reading.currentReading)}\n'
                                    '${Formatters.date(reading.readingDate)} • ${Formatters.date(reading.billingPeriodStart)}–${Formatters.date(reading.billingPeriodEnd)}',
                                  ),
                                  isThreeLine: true,
                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        _openForm(reading);
                                      } else if (value == 'delete') {
                                        _delete(reading);
                                      }
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem(
                                        value: 'edit',
                                        child: Text('Edit'),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        child: Text('Delete'),
                                      ),
                                    ],
                                  ),
                                  onTap: () => _showDetails(reading),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
    );
  }

  Widget _summaryColumn(
    BuildContext context,
    String label,
    String value,
    String subtitle,
  ) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: theme.textTheme.bodySmall),
      ],
    );
  }

  Future<void> _showDetails(MeterReading reading) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Meter Reading Details',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text('Previous reading: ${Formatters.kwh(reading.previousReading)}'),
            Text('Current reading: ${Formatters.kwh(reading.currentReading)}'),
            Text('Units consumed: ${Formatters.kwh(reading.unitsConsumed)}'),
            Text('Reading date: ${Formatters.date(reading.readingDate)}'),
            Text(
              'Billing period: ${Formatters.date(reading.billingPeriodStart)} – ${Formatters.date(reading.billingPeriodEnd)}',
            ),
            if (reading.note.isNotEmpty) Text('Notes: ${reading.note}'),
            Text(
              reading.isMeterReset
                  ? 'Meter rollover/reset recorded'
                  : 'Normal meter difference',
            ),
          ],
        ),
      ),
    );
  }
}
