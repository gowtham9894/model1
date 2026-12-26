import 'dart:convert';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../data/models/billing_settings.dart';
import '../../data/models/household_settings.dart';
import '../../data/models/notification_settings.dart';
import '../../data/models/tariff_slab.dart';
import '../../data/repositories/household_settings_repository.dart';
import '../../data/repositories/tariff_repository.dart';
import '../../data/services/notification_service.dart';
import '../../data/storage/local_storage.dart';
import '../reports/export_file.dart';
import 'widgets/slab_editor_sheet.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = true;
  Object? _error;
  HouseholdSettings _household =
      const HouseholdSettings(id: 'household-primary');
  BillingSettings _billing = const BillingSettings();
  NotificationSettings _notifications = const NotificationSettings();
  List<TariffSlab> _tariffs = const [];
  String? _selectedTariffKey;
  int _applianceCount = 0;
  int _meterCount = 0;
  int _billCount = 0;

  final _householdName = TextEditingController();
  final _householdSize = TextEditingController(text: '1');
  final _provider = TextEditingController();
  final _region = TextEditingController();
  final _meterNumber = TextEditingController();
  final _billingCycle = TextEditingController(text: '1');
  final _fixedCharge = TextEditingController(text: '50');
  final _taxPercent = TextEditingController(text: '5');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _householdName.dispose();
    _householdSize.dispose();
    _provider.dispose();
    _region.dispose();
    _meterNumber.dispose();
    _billingCycle.dispose();
    _fixedCharge.dispose();
    _taxPercent.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final controller = AppControllerScope.of(context);
      final database = controller.database;
      final appState = controller.state;
      final household = await HouseholdSettingsRepository(database).get();
      final tariffs = await TariffRepository(database).getTariffs();
      final db = await database.database;
      final applianceRows = await db.query('appliances', columns: ['id']);
      final meterRows = await db.query('meter_readings', columns: ['id']);
      final billRows = await db.query('bills', columns: ['id']);

      final savedHousehold =
          household ?? const HouseholdSettings(id: 'household-primary');
      final preferences = Map<String, Object>.from(savedHousehold.preferences);
      final notificationValue = preferences['notifications'];
      final notificationJson = notificationValue is Map
          ? notificationValue.map(
              (key, value) => MapEntry(key.toString(), value as Object),
            )
          : const <String, Object>{};
      final notifications = NotificationSettings.fromJson(notificationJson);
      final billing = appState?.settings ?? const BillingSettings();

      if (!mounted) return;
      setState(() {
        _household = savedHousehold;
        _billing = billing;
        _notifications = notifications;
        _tariffs = tariffs;
        _selectedTariffKey = savedHousehold.tariffCategory;
        _applianceCount = applianceRows.length;
        _meterCount = meterRows.length;
        _billCount = billRows.length;
        _householdName.text = savedHousehold.householdName ?? '';
        _householdSize.text = savedHousehold.householdSize.toString();
        _provider.text = savedHousehold.electricityProvider ?? '';
        _region.text = savedHousehold.location ?? '';
        _meterNumber.text = savedHousehold.meterNumber ?? '';
        _billingCycle.text = billing.billingCycleStartDay.toString();
        _fixedCharge.text = billing.fixedCharge.toString();
        _taxPercent.text = billing.taxPercent.toString();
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tariff & Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView(context)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      _section(
                        context,
                        title: 'Household',
                        icon: Icons.home_outlined,
                        children: [
                          TextField(
                            controller: _householdName,
                            decoration: const InputDecoration(
                              labelText: 'Household name',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _householdSize,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Household members',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _provider,
                            decoration: const InputDecoration(
                              labelText: 'Electricity provider',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _region,
                            decoration: const InputDecoration(
                              labelText: 'Region or service area',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _meterNumber,
                            decoration: const InputDecoration(
                              labelText: 'Meter number',
                            ),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _saveHousehold,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Save household settings'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        context,
                        title: 'Appearance',
                        icon: Icons.palette_outlined,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth < 560) {
                                return DropdownButtonFormField<ThemeMode>(
                                  initialValue: _billing.themeMode,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Appearance',
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: ThemeMode.light,
                                      child: Text('Light theme'),
                                    ),
                                    DropdownMenuItem(
                                      value: ThemeMode.dark,
                                      child: Text('Dark theme'),
                                    ),
                                    DropdownMenuItem(
                                      value: ThemeMode.system,
                                      child: Text('System default'),
                                    ),
                                  ],
                                  onChanged: (mode) {
                                    if (mode != null) _changeTheme(mode);
                                  },
                                );
                              }
                              return SegmentedButton<ThemeMode>(
                                segments: const [
                                  ButtonSegment(
                                    value: ThemeMode.light,
                                    label: Text('Light'),
                                    icon: Icon(Icons.light_mode_outlined),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.dark,
                                    label: Text('Dark'),
                                    icon: Icon(Icons.dark_mode_outlined),
                                  ),
                                  ButtonSegment(
                                    value: ThemeMode.system,
                                    label: Text('System'),
                                    icon:
                                        Icon(Icons.settings_suggest_outlined),
                                  ),
                                ],
                                selected: {_billing.themeMode},
                                onSelectionChanged: (values) =>
                                    _changeTheme(values.first),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        context,
                        title: 'Notifications',
                        icon: Icons.notifications_none_outlined,
                        children: [
                          Text(
                            'Notification scheduling is unavailable in this '
                            'build. Preferences are stored locally.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          _notificationSwitch(
                            'Bill reminders',
                            _notifications.billReminders,
                            (value) => _notifications =
                                _notifications.copyWith(billReminders: value),
                          ),
                          _notificationSwitch(
                            'Meter reading reminders',
                            _notifications.meterReadingReminders,
                            (value) => _notifications = _notifications.copyWith(
                                meterReadingReminders: value),
                          ),
                          _notificationSwitch(
                            'High-consumption alerts',
                            _notifications.highConsumptionAlerts,
                            (value) => _notifications = _notifications.copyWith(
                                highConsumptionAlerts: value),
                          ),
                          _notificationSwitch(
                            'Monthly consumption summaries',
                            _notifications.monthlySummaries,
                            (value) => _notifications = _notifications.copyWith(
                                monthlySummaries: value),
                          ),
                          _notificationSwitch(
                            'Energy-saving reminders',
                            _notifications.energySavingReminders,
                            (value) => _notifications = _notifications.copyWith(
                                energySavingReminders: value),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            onPressed: _saveNotifications,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Save notification settings'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        context,
                        title: 'Billing and tariff',
                        icon: Icons.receipt_long_outlined,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final fields = [
                                TextField(
                                  controller: _billingCycle,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Billing cycle start day',
                                  ),
                                ),
                                TextField(
                                  controller: _fixedCharge,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Fixed charge',
                                  ),
                                ),
                                TextField(
                                  controller: _taxPercent,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Tax percent',
                                  ),
                                ),
                              ];
                              if (constraints.maxWidth < 560) {
                                return Column(
                                  children: [
                                    fields[0],
                                    const SizedBox(height: 10),
                                    fields[1],
                                    const SizedBox(height: 10),
                                    fields[2],
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  Expanded(child: fields[0]),
                                  const SizedBox(width: 10),
                                  Expanded(child: fields[1]),
                                  const SizedBox(width: 10),
                                  Expanded(child: fields[2]),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedTariffKey,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Default tariff configuration',
                            ),
                            items: _tariffConfigurations
                                .map(
                                  (configuration) => DropdownMenuItem<String>(
                                    value: configuration.$1,
                                    child: Text(
                                      configuration.$2,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (value) =>
                                setState(() => _selectedTariffKey = value),
                          ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: _saveBilling,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Save billing preferences'),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Configured tariff plans',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          if (_tariffs.isEmpty)
                            const Text('No tariff slabs configured.')
                          else
                            ..._tariffConfigurations.map(
                              (configuration) => _tariffConfigurationCard(
                                context,
                                configuration.$1,
                                configuration.$3,
                              ),
                            ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _addTariff,
                            icon: const Icon(Icons.add),
                            label: const Text('Add tariff slab'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        context,
                        title: 'Data management',
                        icon: Icons.storage_outlined,
                        children: [
                          Text(
                            '$_applianceCount appliances · $_meterCount meter readings · '
                            '$_billCount saved bills',
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: _exportBackup,
                            icon: const Icon(Icons.backup_outlined),
                            label: const Text('Export data backup'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: _restoreUnavailable,
                            icon: const Icon(Icons.settings_backup_restore),
                            label: const Text('Restore backup'),
                          ),
                          const SizedBox(height: 8),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: theme.colorScheme.error,
                              foregroundColor: theme.colorScheme.onError,
                            ),
                            onPressed: _confirmClearData,
                            icon: const Icon(Icons.delete_forever_outlined),
                            label: const Text('Clear all application data'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _section(
                        context,
                        title: 'About PowerPlan',
                        icon: Icons.info_outline,
                        children: const [
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('PowerPlan'),
                            subtitle: Text(
                              'Home electricity analysis and planning · Version 1.0.0+1',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _errorView(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 44),
            const SizedBox(height: 12),
            const Text('Settings could not be loaded'),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );

  Widget _section(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _notificationSwitch(
    String label,
    bool value,
    ValueChanged<bool> onChanged,
  ) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        value: value,
        onChanged: (value) => setState(() => onChanged(value)),
      );

  List<(String, String, List<TariffSlab>)> get _tariffConfigurations {
    final map = <String, List<TariffSlab>>{};
    for (final slab in _tariffs) {
      final key = '${slab.provider ?? 'Custom'}|${slab.region ?? 'Region'}|'
          '${slab.effectiveDate?.toIso8601String() ?? 'current'}|'
          '${slab.calculationMethod}';
      map.putIfAbsent(key, () => []).add(slab);
    }
    return map.entries
        .map(
          (entry) => (
            entry.key,
            entry.value.first.provider ??
                entry.value.first.region ??
                'Custom tariff',
            [...entry.value]..sort((a, b) => a.minKwh.compareTo(b.minKwh)),
          ),
        )
        .toList();
  }

  Widget _tariffConfigurationCard(
    BuildContext context,
    String key,
    List<TariffSlab> slabs,
  ) {
    final theme = Theme.of(context);
    final first = slabs.first;
    final outdated =
        first.expiryDate != null && first.expiryDate!.isBefore(DateTime.now());
    final future = first.effectiveDate != null &&
        first.effectiveDate!.isAfter(DateTime.now());
    final status = outdated
        ? 'Outdated'
        : future
            ? 'Upcoming'
            : 'Active';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    first.provider ?? first.region ?? 'Custom tariff',
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Chip(
                  label: Text(status),
                  side: BorderSide(
                    color: outdated
                        ? theme.colorScheme.error
                        : theme.colorScheme.outlineVariant,
                  ),
                ),
              ],
            ),
            Text(
              '${slabs.length} slab(s) · ${first.region ?? 'No region'}',
              style: theme.textTheme.bodySmall,
            ),
            if (first.effectiveDate != null)
              Text(
                'Effective: ${first.effectiveDate!.day}/${first.effectiveDate!.month}/${first.effectiveDate!.year}',
                style: theme.textTheme.bodySmall,
              ),
            if (first.expiryDate != null)
              Text(
                'Expires: ${first.expiryDate!.day}/${first.expiryDate!.month}/${first.expiryDate!.year}',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final slab in slabs)
                  OutlinedButton(
                    onPressed: () => _editTariff(slab),
                    child: Text(slab.label),
                  ),
                IconButton(
                  tooltip: 'Delete tariff slab',
                  onPressed: () => _deleteTariff(first),
                  icon: Icon(
                    Icons.delete_outline,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveHousehold() async {
    final size = int.tryParse(_householdSize.text.trim());
    if (size == null || size < 1) {
      _snack('Household size must be at least 1.');
      return;
    }
    try {
      final preferences = Map<String, Object>.from(_household.preferences);
      preferences['notifications'] = _notifications.toJson();
      final updated = HouseholdSettings(
        id: _household.id,
        householdName: _householdName.text.trim().isEmpty
            ? null
            : _householdName.text.trim(),
        householdSize: size,
        location: _region.text.trim().isEmpty ? null : _region.text.trim(),
        electricityProvider:
            _provider.text.trim().isEmpty ? null : _provider.text.trim(),
        tariffCategory: _selectedTariffKey,
        meterNumber:
            _meterNumber.text.trim().isEmpty ? null : _meterNumber.text.trim(),
        preferences: preferences,
      );
      await HouseholdSettingsRepository(
        AppControllerScope.of(context).database,
      ).save(updated);
      setState(() => _household = updated);
      _snack('Household settings saved');
    } catch (error) {
      _snack('Could not save household settings: $error');
    }
  }

  Future<void> _changeTheme(ThemeMode mode) async {
    setState(() {
      _billing = _billing.copyWith(themeMode: mode);
    });
    ThemeModeScope.of(context).value = mode;
    await _persistBilling();
  }

  Future<void> _saveBilling() async {
    await _persistBilling();
  }

  Future<void> _persistBilling() async {
    final cycle = int.tryParse(_billingCycle.text.trim());
    final fixed = double.tryParse(_fixedCharge.text.trim());
    final tax = double.tryParse(_taxPercent.text.trim());
    if (cycle == null || cycle < 1 || cycle > 31) {
      _snack('Billing cycle start day must be between 1 and 31.');
      return;
    }
    if (fixed == null || fixed < 0 || tax == null || tax < 0) {
      _snack('Fixed charge and tax must be non-negative.');
      return;
    }
    final billing = _billing.copyWith(
      billingCycleStartDay: cycle,
      fixedCharge: fixed,
      taxPercent: tax,
    );
    final controller = AppControllerScope.of(context);
    final appState = controller.state;
    if (appState != null) {
      await controller.save(AppState(
        appliances: appState.appliances,
        meterReadings: appState.meterReadings,
        slabs: appState.slabs,
        settings: billing,
      ));
    }
    final preferences = Map<String, Object>.from(_household.preferences);
    preferences['notifications'] = _notifications.toJson();
    final household = HouseholdSettings(
      id: _household.id,
      householdName: _householdName.text.trim().isEmpty
          ? null
          : _householdName.text.trim(),
      householdSize: int.tryParse(_householdSize.text.trim()) ?? 1,
      location: _region.text.trim().isEmpty ? null : _region.text.trim(),
      electricityProvider:
          _provider.text.trim().isEmpty ? null : _provider.text.trim(),
      tariffCategory: _selectedTariffKey,
      meterNumber:
          _meterNumber.text.trim().isEmpty ? null : _meterNumber.text.trim(),
      preferences: preferences,
    );
    try {
      await HouseholdSettingsRepository(controller.database).save(household);
      setState(() {
        _billing = billing;
        _household = household;
      });
      _snack('Billing preferences saved');
    } catch (error) {
      _snack('Could not save billing preferences: $error');
    }
  }

  Future<void> _saveNotifications() async {
    try {
      final preferences = Map<String, Object>.from(_household.preferences);
      preferences['notifications'] = _notifications.toJson();
      final household = HouseholdSettings(
        id: _household.id,
        householdName: _householdName.text.trim().isEmpty
            ? null
            : _householdName.text.trim(),
        householdSize: int.tryParse(_householdSize.text.trim()) ?? 1,
        location: _region.text.trim().isEmpty ? null : _region.text.trim(),
        electricityProvider:
            _provider.text.trim().isEmpty ? null : _provider.text.trim(),
        tariffCategory: _selectedTariffKey,
        meterNumber:
            _meterNumber.text.trim().isEmpty ? null : _meterNumber.text.trim(),
        preferences: preferences,
      );
      await HouseholdSettingsRepository(
        AppControllerScope.of(context).database,
      ).save(household);
      final result = await const PowerPlanNotificationService()
          .requestPermission(_notifications);
      await const PowerPlanNotificationService().reschedule(_notifications);
      setState(() => _household = household);
      _snack(result.message);
    } catch (error) {
      _snack('Could not save notification settings: $error');
    }
  }

  Future<void> _addTariff() async {
    final tariff = await showModalBottomSheet<TariffSlab>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const SlabEditorSheet(),
    );
    if (tariff == null || !mounted) return;
    try {
      final tariffToSave = tariff.copyWith(
          id: 'tariff-${DateTime.now().millisecondsSinceEpoch}');
      await TariffRepository(
        AppControllerScope.of(context).database,
      ).saveTariff(tariffToSave);
      await _load();
      _snack('Tariff slab saved');
    } catch (error) {
      _snack('Could not save tariff: $error');
    }
  }

  Future<void> _editTariff(TariffSlab slab) async {
    final tariff = await showModalBottomSheet<TariffSlab>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => SlabEditorSheet(tariff: slab),
    );
    if (tariff == null || !mounted) return;
    try {
      await TariffRepository(
        AppControllerScope.of(context).database,
      ).updateTariff(tariff.copyWith(id: slab.id));
      await _load();
      _snack('Tariff slab updated');
    } catch (error) {
      _snack('Could not update tariff: $error');
    }
  }

  Future<void> _deleteTariff(TariffSlab slab) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete tariff slab?'),
        content: Text(
          'Remove "${slab.label}"? Existing saved bills will keep their historical tariff data.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await TariffRepository(
        AppControllerScope.of(context).database,
      ).deleteTariff(slab.id);
      await _load();
      _snack('Tariff slab deleted');
    } catch (error) {
      _snack('Could not delete tariff: $error');
    }
  }

  Future<void> _exportBackup() async {
    try {
      final database = AppControllerScope.of(context).database;
      final db = await database.database;
      final backup = <String, Object?>{
        'powerplanBackupVersion': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'householdSettings':
            _household.preferences.isEmpty ? null : _household.preferences,
        'appliances': await db.query('appliances'),
        'meterReadings': await db.query('meter_readings'),
        'tariffs': await db.query('tariffs'),
        'bills': await db.query('bills'),
        'consumptionHistory': await db.query('consumption_history'),
      };
      final json = const JsonEncoder.withIndent('  ').convert(backup);
      final fileName =
          'powerplan-backup-${DateTime.now().millisecondsSinceEpoch}.json';
      final result = await downloadCsvFile(json, fileName);
      _snack(result);
    } catch (error) {
      _snack('Backup export failed: $error');
    }
  }

  void _restoreUnavailable() {
    _snack(
      'Safe backup restore is unavailable in this build. No data was changed.',
    );
  }

  Future<void> _confirmClearData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all application data?'),
        content: const Text(
          'This permanently removes local appliances, meter readings, bills, '
          'tariffs, household settings, recommendations, and backup history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear data'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final controller = AppControllerScope.of(context);
      await controller.repository.clear();
      await controller.database.deleteDatabase();
      await controller.database.markSampleDataInitialized();
      await controller.save(const AppState(
        appliances: [],
        meterReadings: [],
        slabs: [],
        settings: BillingSettings(),
      ));
      if (!mounted) return;
      setState(() {
        _household = const HouseholdSettings(id: 'household-primary');
        _billing = const BillingSettings();
        _notifications = const NotificationSettings();
        _tariffs = const [];
        _selectedTariffKey = null;
        _applianceCount = 0;
        _meterCount = 0;
        _billCount = 0;
      });
      ThemeModeScope.of(context).value = ThemeMode.system;
      _snack('Application data cleared');
    } catch (error) {
      _snack('Could not clear application data: $error');
    }
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
