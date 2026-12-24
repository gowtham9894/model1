import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/slab_badge.dart';
import '../../data/models/billing_settings.dart';
import '../../data/services/bill_calculator.dart';
import '../../data/storage/seed_data.dart';

/// Home electricity overview (M1 shell preview; live data arrives in M2).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final estimate = const BillCalculator().calculate(
      totalKwh: 250,
      slabs: SeedData.defaultSlabs(),
      settings: const BillingSettings(),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('PowerPlan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.brightness_6_outlined),
            tooltip: 'Toggle theme',
            onPressed: () {
              final mode = theme.brightness == Brightness.light
                  ? ThemeMode.dark
                  : ThemeMode.light;
              ThemeModeScope.of(context).value = mode;
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              'Track appliances, meter readings and tariff slabs',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Estimated Monthly Bill',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SlabBadge(
                        label: estimate.activeSlabLabel,
                        tone: SlabTone.warning,
                        icon: Icons.bolt,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    Formatters.currency(estimate.totalBill),
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${Formatters.kwh(estimate.totalKwh)} across progressive tariff slabs',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Energy Charge',
                  value: Formatters.currency(estimate.energyCharge),
                  subtitle: 'Before fixed charge & tax',
                  icon: Icons.bolt_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MetricCard(
                  label: 'Headroom',
                  value: estimate.headroomToNextSlab == null
                      ? 'Top slab'
                      : Formatters.kwh(estimate.headroomToNextSlab!),
                  subtitle: 'Before next slab rate',
                  icon: Icons.trending_up,
                  valueColor: AppTheme.statusOf(context).safe,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Shell preview — connect appliances and meter readings in the next milestone to see your live household estimate.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
