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

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 96,
          floating: false,
          pinned: false,
          title: const Text('Home Management'),
          actions: [
            IconButton(
              icon: const Icon(Icons.brightness_6_outlined),
              tooltip: 'Toggle theme',
              onPressed: () {
                final mode = theme.brightness == Brightness.light
                    ? ThemeMode.dark
                    : ThemeMode.light;
                // M1 shell preview uses a local theme override until Settings is wired.
                MaterialApp.of(context);
                _toggleTheme(context, mode);
              },
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Padding(
              padding: const EdgeInsets.fromLTRB(20, 62, 20, 12),
              child: Text(
                'Track appliances, meter readings and tariff slabs',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Estimated Monthly Bill',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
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
            ]),
          ),
        ),
      ],
    );
  }

  void _toggleTheme(BuildContext context, ThemeMode mode) {
    final navigator = Navigator.of(context);
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => Theme(
          data: mode == ThemeMode.dark ? AppTheme.dark : AppTheme.light,
          child: const _ThemePreview(),
        ),
      ),
    );
  }
}

class _ThemePreview extends StatelessWidget {
  const _ThemePreview();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dark theme preview')),
      body: const Center(child: Text('Material 3 light + dark themes ready.')),
    );
  }
}
