import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../data/models/appliance.dart';
import '../../data/repositories/appliance_repository.dart';
import 'appliance_metrics.dart';
import 'widgets/appliance_form_sheet.dart';

class AppliancesScreen extends StatefulWidget {
  const AppliancesScreen({super.key});

  @override
  State<AppliancesScreen> createState() => _AppliancesScreenState();
}

class _AppliancesScreenState extends State<AppliancesScreen> {
  bool _loading = true;
  Object? _error;
  List<Appliance> _appliances = const [];
  String _search = '';
  ApplianceCategory? _category;
  bool? _activeFilter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading && _appliances.isEmpty && _error == null) {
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
      final appliances =
          await ApplianceRepository(database).getAllAppliances();
      if (!mounted) return;
      setState(() {
        _appliances = appliances;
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

  List<Appliance> get _filtered => ApplianceMetrics.filter(
        _appliances,
        search: _search,
        category: _category,
        isActive: _activeFilter,
      );

  Future<void> _openForm([Appliance? appliance]) async {
    final result = await showModalBottomSheet<Appliance>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ApplianceFormSheet(appliance: appliance),
    );
    if (result == null || !mounted) return;

    final repository =
        ApplianceRepository(AppControllerScope.of(context).database);
    try {
      if (appliance == null) {
        await repository.addAppliance(result);
      } else {
        await repository.updateAppliance(result);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appliance == null
              ? 'Appliance added'
              : 'Appliance updated'),
        ),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save appliance: $error')),
      );
    }
  }

  Future<void> _toggle(Appliance appliance, bool value) async {
    try {
      await ApplianceRepository(
        AppControllerScope.of(context).database,
      ).updateAppliance(appliance.copyWith(isEnabled: value));
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update appliance: $error')),
      );
    }
  }

  Future<void> _delete(Appliance appliance) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Delete appliance?',
      message:
          'Remove ${appliance.name} permanently? This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;
    try {
      await ApplianceRepository(
        AppControllerScope.of(context).database,
      ).deleteAppliance(appliance.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appliance deleted')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete appliance: $error')),
      );
    }
  }

  Future<void> _showDetails(Appliance appliance) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ApplianceDetailsSheet(
        appliance: appliance,
        onEdit: () {
          Navigator.of(context).pop();
          _openForm(appliance);
        },
        onDelete: () {
          Navigator.of(context).pop();
          _delete(appliance);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = _appliances.where((item) => item.isEnabled).toList();
    final total = ApplianceMetrics.totalMonthlyKwh(active);
    final highest = ApplianceMetrics.highestConsumer(active);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appliances'),
        actions: [
          IconButton(
            tooltip: 'Add appliance',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Appliance'),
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
                        const Text('Appliance data could not be loaded.',
                            textAlign: TextAlign.center),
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
                      final filtered = _filtered;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${active.length} active • ${_appliances.length} total',
                                          style: theme.textTheme.labelLarge,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${Formatters.kwh(total)} estimated monthly',
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (highest != null)
                                          Text(
                                            'Highest: ${highest.name} (${Formatters.kwh(highest.monthlyKwh)})',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.bolt,
                                    size: 38,
                                    color: theme.colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            decoration: const InputDecoration(
                              labelText: 'Search appliances',
                              prefixIcon: Icon(Icons.search),
                            ),
                            onChanged: (value) =>
                                setState(() => _search = value),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilterChip(
                                label: const Text('All categories'),
                                selected: _category == null,
                                onSelected: (_) =>
                                    setState(() => _category = null),
                              ),
                              DropdownMenu<ApplianceCategory>(
                                initialSelection: _category,
                                label: const Text('Category'),
                                dropdownMenuEntries: ApplianceCategory.values
                                    .map(
                                      (category) =>
                                          DropdownMenuEntry(
                                        value: category,
                                        label: category.label,
                                      ),
                                    )
                                    .toList(),
                                onSelected: (value) =>
                                    setState(() => _category = value),
                              ),
                              FilterChip(
                                label: const Text('Active'),
                                selected: _activeFilter == true,
                                onSelected: (selected) => setState(
                                    () => _activeFilter = selected ? true : null),
                              ),
                              FilterChip(
                                label: const Text('Inactive'),
                                selected: _activeFilter == false,
                                onSelected: (selected) => setState(
                                    () => _activeFilter = selected ? false : null),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (filtered.isEmpty)
                            const Card(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 48),
                                child: Column(
                                  children: [
                                    Icon(Icons.devices_other_outlined, size: 44),
                                    SizedBox(height: 10),
                                    Text('No appliances found'),
                                    SizedBox(height: 4),
                                    Text(
                                      'Add an appliance or adjust the filters.',
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            GridView.builder(
                              shrinkWrap: true,
                              physics:
                                  const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: wide ? 2 : 1,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                mainAxisExtent: 188,
                              ),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final appliance = filtered[index];
                                return _ApplianceCard(
                                  appliance: appliance,
                                  onTap: () => _showDetails(appliance),
                                  onToggle: (value) =>
                                      _toggle(appliance, value),
                                  onEdit: () => _openForm(appliance),
                                  onDelete: () => _delete(appliance),
                                );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                ),
    );
  }
}

class _ApplianceCard extends StatelessWidget {
  const _ApplianceCard({
    required this.appliance,
    required this.onTap,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Appliance appliance;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      appliance.category.icon,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appliance.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          appliance.category.label,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: appliance.isEnabled,
                    onChanged: onToggle,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '${appliance.watts.toStringAsFixed(0)} W • Qty ${appliance.quantity}',
              ),
              Text(
                '${appliance.dailyHours.toStringAsFixed(1)} hr/day • ${appliance.daysPerMonth} days/month',
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      Formatters.kwh(appliance.monthlyKwh),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplianceDetailsSheet extends StatelessWidget {
  const _ApplianceDetailsSheet({
    required this.appliance,
    required this.onEdit,
    required this.onDelete,
  });

  final Appliance appliance;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(appliance.category.icon,
                  size: 32, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  appliance.name,
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Chip(
                label: Text(appliance.isEnabled ? 'Active' : 'Inactive'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Category: ${appliance.category.label}'),
          Text('Power rating: ${appliance.watts.toStringAsFixed(0)} W'),
          Text('Quantity: ${appliance.quantity}'),
          Text(
              'Daily usage: ${appliance.dailyHours.toStringAsFixed(1)} hours'),
          Text('Monthly usage: ${appliance.daysPerMonth} days'),
          const SizedBox(height: 10),
          Text(
            'Estimated monthly consumption: ${Formatters.kwh(appliance.monthlyKwh)}',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const Text('Estimate, not actual meter consumption.'),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
