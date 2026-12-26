import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/appliance.dart';
import '../../data/models/billing_settings.dart';
import '../../data/models/energy_saving_recommendation.dart';
import '../../data/repositories/appliance_repository.dart';
import '../../data/repositories/energy_saving_repository.dart';
import '../../data/repositories/meter_reading_repository.dart';
import '../../data/repositories/tariff_repository.dart';
import '../../data/services/smart_savings_engine.dart';
import '../../data/services/tips_engine.dart';

/// Smart recommendations and general energy-saving guidance.
class EnergySavingScreen extends StatefulWidget {
  const EnergySavingScreen({super.key});

  @override
  State<EnergySavingScreen> createState() => _EnergySavingScreenState();
}

class _EnergySavingScreenState extends State<EnergySavingScreen> {
  bool _loading = true;
  Object? _error;
  List<EnergySavingRecommendation> _recommendations = const [];
  List<Appliance> _appliances = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _recommendations.isEmpty && _error == null) _load();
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
      final appliances = await ApplianceRepository(database).getAllAppliances();
      final readings = await MeterReadingRepository(database).getAllReadings();
      final tariffs = await TariffRepository(database).getTariffs();
      final repository = EnergySavingRepository(database);
      final saved = await repository.getAll();
      final generated = const SmartSavingsEngine().generate(
        now: DateTime.now(),
        appliances: appliances,
        readings: readings,
        tariffs: tariffs,
        settings: controller.state?.settings ?? const BillingSettings(),
      );

      final savedById = {for (final item in saved) item.id: item};
      final merged = <EnergySavingRecommendation>[];
      for (final generatedItem in generated) {
        final previous = savedById[generatedItem.id];
        final item = previous == null
            ? generatedItem
            : generatedItem.copyWith(
                isCompleted: previous.isCompleted,
                isDismissed: previous.isDismissed,
              );
        merged.add(item);
        if (previous == null) {
          try {
            await repository.add(item);
          } on StateError {
            // A concurrent refresh may already have inserted the same id.
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _appliances = appliances;
        _recommendations = [
          ...merged,
          ...saved.where((item) =>
              !merged.any((generatedItem) => generatedItem.id == item.id)),
        ];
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

  Future<void> _setStatus(
    EnergySavingRecommendation recommendation, {
    bool? isCompleted,
    bool? isDismissed,
  }) async {
    final updated = recommendation.copyWith(
      isCompleted: isCompleted,
      isDismissed: isDismissed,
    );
    try {
      await EnergySavingRepository(
        AppControllerScope.of(context).database,
      ).updateStatus(updated);
      if (!mounted) return;
      setState(() {
        _recommendations = _recommendations
            .map((item) => item.id == updated.id ? updated : item)
            .toList();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update recommendation: $error')),
      );
    }
  }

  double get _applianceEstimate => _appliances.fold(
        0,
        (total, appliance) =>
            total + (appliance.isEnabled ? appliance.monthlyKwh : 0),
      );

  Appliance? get _highest {
    final active = _appliances
        .where((appliance) => appliance.isEnabled)
        .toList()
      ..sort((a, b) => b.monthlyKwh.compareTo(a.monthlyKwh));
    return active.isEmpty ? null : active.first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Energy Saving')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView(context)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _content(context, theme),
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
          const Text('Energy-saving data could not be loaded'),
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

  Widget _content(BuildContext context, ThemeData theme) {
    final active = _recommendations
        .where((item) => !item.isCompleted && !item.isDismissed)
        .toList();
    final completed =
        _recommendations.where((item) => item.isCompleted).toList();
    final dismissed =
        _recommendations.where((item) => item.isDismissed).toList();
    final categories =
        <String>{for (final item in active) item.category}.toList()..sort();
    final totalPotential = active.fold<double>(
      0,
      (total, item) => total + item.estimatedUnitsSaved,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 850;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _summaryCards(context, totalPotential, wide),
            const SizedBox(height: 16),
            Text(
              'Personalized recommendations',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            if (active.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Icon(Icons.eco_outlined,
                          color: theme.colorScheme.primary),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'No active recommendations. Review the completed list or refresh after updating appliances.',
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (final category in categories) ...[
                const SizedBox(height: 8),
                Text(
                  category,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...active.where((item) => item.category == category).map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _recommendationCard(context, item),
                      ),
                    ),
              ],
            if (completed.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Completed recommendations',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ...completed.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _recommendationCard(context, item),
                ),
              ),
            ],
            if (dismissed.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Dismissed',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...dismissed.map(
                (item) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.visibility_off_outlined),
                    title: Text(item.title),
                    subtitle: const Text('Dismissed · kept in history'),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _generalTipsCard(context),
          ],
        );
      },
    );
  }

  Widget _summaryCards(
    BuildContext context,
    double totalPotential,
    bool wide,
  ) {
    final highest = _highest;
    final savingsCount = _recommendations
        .where((item) =>
            !item.isCompleted &&
            !item.isDismissed &&
            item.estimatedUnitsSaved > 0)
        .length;
    final cards = [
      _SummaryCard(
        label: 'Estimated household use',
        value: Formatters.kwh(_applianceEstimate),
        detail:
            '${_appliances.where((item) => item.isEnabled).length} active appliances',
        icon: Icons.bolt_outlined,
      ),
      _SummaryCard(
        label: 'Highest consumer',
        value: highest?.name ?? 'No appliance',
        detail: highest == null
            ? 'Add active appliances'
            : Formatters.kwh(highest.monthlyKwh),
        icon: Icons.trending_up,
      ),
      _SummaryCard(
        label: 'Potential opportunity',
        value: Formatters.kwh(totalPotential),
        detail: '$savingsCount estimated savings opportunities',
        icon: Icons.savings_outlined,
      ),
    ];
    return GridView.count(
      crossAxisCount: wide ? 3 : 1,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: wide ? 1.7 : 3.3,
      children: cards,
    );
  }

  Widget _recommendationCard(
    BuildContext context,
    EnergySavingRecommendation item,
  ) {
    final theme = Theme.of(context);
    final priorityColor = switch (item.priority) {
      'high' => theme.colorScheme.error,
      'low' => theme.colorScheme.onSurfaceVariant,
      _ => theme.colorScheme.tertiary,
    };
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openDetails(context, item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${item.priority.toUpperCase()} PRIORITY',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: priorityColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.description,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.eco_outlined, size: 17),
                    label: Text('~${Formatters.kwh(item.estimatedUnitsSaved)}'),
                  ),
                  if (item.estimatedMoneySaved != null)
                    Chip(
                      avatar: const Icon(Icons.currency_rupee, size: 17),
                      label: Text(
                        '~${Formatters.currency(item.estimatedMoneySaved!)}',
                      ),
                    ),
                  if (item.isCompleted)
                    const Chip(
                      avatar: Icon(Icons.check_circle_outline, size: 17),
                      label: Text('Completed'),
                    ),
                ],
              ),
              if (!item.isCompleted && !item.isDismissed) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _setStatus(item, isCompleted: true),
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Mark completed'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _setStatus(item, isDismissed: true),
                      icon: const Icon(Icons.visibility_off_outlined, size: 18),
                      label: const Text('Dismiss'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDetails(
    BuildContext context,
    EnergySavingRecommendation item,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              _detailRow(context, 'Description', item.description),
              _detailRow(context, 'Why this appeared', item.reason),
              _detailRow(context, 'Suggested action', item.suggestedAction),
              if (item.applianceName != null)
                _detailRow(context, 'Related appliance', item.applianceName!),
              _detailRow(
                context,
                'Estimated energy saving',
                item.estimatedUnitsSaved == 0
                    ? 'No estimated kWh reduction claimed'
                    : '~${Formatters.kwh(item.estimatedUnitsSaved)}',
              ),
              _detailRow(
                context,
                'Estimated financial saving',
                item.estimatedMoneySaved == null
                    ? 'Not available because tariff data is unavailable'
                    : '~${Formatters.currency(item.estimatedMoneySaved!)}',
              ),
              _detailRow(
                context,
                'Calculation assumptions',
                item.assumptions.isEmpty
                    ? 'No savings formula was applied.'
                    : item.assumptions,
              ),
              const SizedBox(height: 16),
              if (!item.isCompleted && !item.isDismissed)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          _setStatus(item, isCompleted: true);
                        },
                        child: const Text('Mark completed'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _setStatus(item, isDismissed: true);
                      },
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(value),
        ],
      ),
    );
  }

  Widget _generalTipsCard(BuildContext context) {
    final theme = Theme.of(context);
    final tips = const TipsEngine().generalTips;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'General energy-saving tips',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'General guidance · not personalized from your household data',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            ...tips.map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.eco_outlined,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tip.title,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            tip.description,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;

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
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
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
