import 'dart:convert';

import 'package:flutter/material.dart';

import '../../app.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/bill_record.dart';
import '../../data/models/meter_reading.dart';
import '../../data/models/tariff_slab.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/meter_reading_repository.dart';
import '../../data/repositories/tariff_repository.dart';
import '../../data/services/bill_calculator.dart';

class BillCalculatorScreen extends StatefulWidget {
  const BillCalculatorScreen({super.key});

  @override
  State<BillCalculatorScreen> createState() => _BillCalculatorScreenState();
}

class _BillCalculatorScreenState extends State<BillCalculatorScreen> {
  bool _loading = true;
  Object? _error;
  List<TariffSlab> _tariffs = [];
  List<MeterReading> _readings = [];
  List<BillRecord> _savedBills = [];
  MeterReading? _previousReading;
  MeterReading? _currentReading;
  int _method = 0;
  final _manualController = TextEditingController();
  final _additionalController = TextEditingController(text: '0');
  final _taxController = TextEditingController(text: '0');
  DetailedBillEstimate? _result;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _manualController.dispose();
    _additionalController.dispose();
    _taxController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final database = AppControllerScope.of(context).database;
      final tariffs = await TariffRepository(database).getTariffs();
      final readings =
          await MeterReadingRepository(database).getAllReadings();
      final bills = await BillRepository(database).getBills();
      if (!mounted) return;
      setState(() {
        _tariffs = tariffs;
        _readings = readings;
        _savedBills = bills;
        if (readings.isNotEmpty) {
          _currentReading = readings.first;
          _previousReading = readings.length > 1 ? readings[1] : null;
        }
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

  List<List<TariffSlab>> get _tariffConfigurations {
    final grouped = <String, List<TariffSlab>>{};
    for (final slab in _tariffs) {
      final key =
          '${slab.provider ?? 'Custom'}|${slab.region ?? 'Region'}|${slab.effectiveDate?.toIso8601String() ?? 'current'}|${slab.calculationMethod}';
      grouped.putIfAbsent(key, () => []).add(slab);
    }
    return grouped.values
        .map((items) => [...items]..sort((a, b) => a.minKwh.compareTo(b.minKwh)))
        .toList();
  }

  List<TariffSlab>? _selectedTariff;

  double get _units {
    if (_method == 1) {
      return double.tryParse(_manualController.text.trim()) ?? -1;
    }
    if (_previousReading == null || _currentReading == null) return -1;
    if (_currentReading!.isMeterReset) {
      return _currentReading!.currentReading;
    }
    return _currentReading!.currentReading -
        _previousReading!.currentReading;
  }

  DateTime get _billingStart {
    if (_method == 0 && _currentReading != null) {
      return _currentReading!.billingPeriodStart;
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  DateTime get _billingEnd {
    if (_method == 0 && _currentReading != null) {
      return _currentReading!.billingPeriodEnd;
    }
    final now = DateTime.now();
    return DateTime(now.year, now.month + 1, 0);
  }

  void _calculate() {
    final units = _units;
    if (units < 0 || !units.isFinite) {
      _showError('Enter a valid non-negative consumption value.');
      return;
    }
    if (_selectedTariff == null || _selectedTariff!.isEmpty) {
      _showError('Select an available tariff configuration.');
      return;
    }
    final additional =
        double.tryParse(_additionalController.text.trim()) ?? -1;
    final tax = double.tryParse(_taxController.text.trim()) ?? -1;
    if (additional < 0 || tax < 0) {
      _showError('Additional charges and tax must be non-negative.');
      return;
    }
    try {
      final result = const BillCalculator().calculateDetailed(
        totalKwh: units,
        slabs: _selectedTariff!,
        additionalCharges: additional,
        taxPercent: tax,
      );
      setState(() => _result = result);
    } catch (error) {
      _showError(error.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _save() async {
    if (_result == null ||
        _saving ||
        _selectedTariff == null ||
        _selectedTariff!.isEmpty) {
      return;
    }
    setState(() => _saving = true);
    try {
      final result = _result!;
      final tariff = _selectedTariff!.first;
      final duplicateKey =
          '${tariff.id}|${tariff.effectiveDate?.millisecondsSinceEpoch ?? 0}|'
          '${_billingStart.toIso8601String()}|${_billingEnd.toIso8601String()}|'
          '${result.totalKwh}|${result.totalBill.toStringAsFixed(2)}';
      final breakdown = jsonEncode(result.slabs
          .map((slab) => {
                'slabId': slab.slabId,
                'slabName': slab.slabName,
                'minKwh': slab.minKwh,
                'maxKwh': slab.maxKwh,
                'ratePerKwh': slab.ratePerKwh,
                'unitsInSlab': slab.unitsInSlab,
                'charge': slab.charge,
              })
          .toList());
      final bill = BillRecord(
        id: '',
        billingPeriodStart: _billingStart,
        billingPeriodEnd: _billingEnd,
        unitsConsumed: result.totalKwh,
        energyCharges: result.energyCharge,
        fixedCharges: result.fixedCharge,
        additionalCharges: result.additionalCharges,
        taxes: result.taxAmount,
        totalBill: result.totalBill,
        tariffReference: _selectedTariff!.map((slab) => slab.id).join(','),
        tariffVersion:
            tariff.effectiveDate?.toIso8601String() ?? 'current-configuration',
        calculationDate: DateTime.now(),
        breakdownJson: breakdown,
        source: 'estimate',
        duplicateKey: duplicateKey,
      );
      await BillRepository(
        AppControllerScope.of(context).database,
      ).saveBill(bill);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estimated bill saved')),
      );
    } catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Bill Calculator')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline,
                          size: 44,
                          color: theme.colorScheme.error),
                      const SizedBox(height: 12),
                      const Text('Bill calculator data could not be loaded'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 850;
                      final left = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _methodCard(context),
                          const SizedBox(height: 12),
                          _tariffCard(context),
                          const SizedBox(height: 12),
                          _chargesCard(context),
                        ],
                      );
                      final right = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _breakdownCard(context),
                          const SizedBox(height: 12),
                          _historyCard(context),
                        ],
                      );
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: wide
                            ? [
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 5, child: left),
                                    const SizedBox(width: 12),
                                    Expanded(flex: 6, child: right),
                                  ],
                                ),
                              ]
                            : [
                                left,
                                const SizedBox(height: 12),
                                right,
                              ],
                      );
                    },
                  ),
                ),
    );
  }

  Widget _methodCard(BuildContext context) {
    final configurations = _tariffConfigurations;
    if (_selectedTariff == null && configurations.isNotEmpty) {
      _selectedTariff = configurations.first;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Calculation Method',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 440) {
                  return DropdownButtonFormField<int>(
                    initialValue: _method,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Calculation method'),
                    items: const [
                      DropdownMenuItem(
                        value: 0,
                        child: Text('Meter readings'),
                      ),
                      DropdownMenuItem(
                        value: 1,
                        child: Text('Manual units'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _method = value;
                        _result = null;
                      });
                    },
                  );
                }
                return SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      label: Text('Meter readings'),
                      icon: Icon(Icons.speed_outlined),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('Manual units'),
                      icon: Icon(Icons.edit_outlined),
                    ),
                  ],
                  selected: {_method},
                  onSelectionChanged: (values) {
                    setState(() {
                      _method = values.first;
                      _result = null;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 12),
            if (_method == 0) ...[
              DropdownButtonFormField<MeterReading>(
                initialValue: _previousReading,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Previous meter reading'),
                items: _readings
                    .map((reading) => DropdownMenuItem(
                          value: reading,
                          child: Text(
                            '${Formatters.kwh(reading.currentReading)} • ${Formatters.date(reading.readingDate)}',
                          ),
                        ))
                    .toList(),
                onChanged: (value) =>
                    setState(() {
                      _previousReading = value;
                      _result = null;
                    }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<MeterReading>(
                initialValue: _currentReading,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Current meter reading'),
                items: _readings
                    .map((reading) => DropdownMenuItem(
                          value: reading,
                          child: Text(
                            '${Formatters.kwh(reading.currentReading)} • ${Formatters.date(reading.readingDate)}',
                          ),
                        ))
                    .toList(),
                onChanged: (value) =>
                    setState(() {
                      _currentReading = value;
                      _result = null;
                    }),
              ),
              const SizedBox(height: 8),
              Text(
                _units >= 0
                    ? 'Units consumed: ${Formatters.kwh(_units)}'
                    : 'Select two valid readings',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ] else
              TextFormField(
                controller: _manualController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Consumed units',
                  suffixText: 'kWh',
                  helperText: 'This calculation is manually entered',
                ),
                onChanged: (_) => setState(() => _result = null),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Calculate Bill'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tariffCard(BuildContext context) {
    final configurations = _tariffConfigurations;
    if (configurations.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tariff configuration missing'),
              SizedBox(height: 6),
              Text(
                'No valid tariff is available. Configure a tariff before calculating a bill.',
              ),
            ],
          ),
        ),
      );
    }
    final selectedIndex = configurations.indexOf(_selectedTariff ?? configurations.first);
    final selected = configurations[selectedIndex.clamp(0, configurations.length - 1)];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tariff',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              initialValue: selectedIndex.clamp(0, configurations.length - 1),
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tariff configuration'),
              items: List.generate(configurations.length, (index) {
                final tariff = configurations[index].first;
                return DropdownMenuItem(
                  value: index,
                  child: Text(
                    '${tariff.provider ?? 'Custom tariff'} • ${tariff.region ?? 'Custom region'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
              onChanged: (index) {
                if (index == null) return;
                setState(() {
                  _selectedTariff = configurations[index];
                  _result = null;
                });
              },
            ),
            const SizedBox(height: 10),
            ...selected.map(
              (slab) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Expanded(child: Text(slab.label)),
                    Text(
                      '${Formatters.currency(slab.ratePerKwh)} / kWh',
                    ),
                  ],
                ),
              ),
            ),
            if (selected.first.effectiveDate != null)
              Text(
                'Effective: ${Formatters.date(selected.first.effectiveDate!)}',
                style: Theme.of(context).textTheme.bodySmall,
              )
            else
              Text(
                'Effective date not recorded',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chargesCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextFormField(
              controller: _additionalController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Additional charges',
                suffixText: '₹',
              ),
              onChanged: (_) => setState(() => _result = null),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _taxController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Tax',
                suffixText: '%',
              ),
              onChanged: (_) => setState(() => _result = null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _breakdownCard(BuildContext context) {
    final result = _result;
    if (result == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('Calculate a bill to see the transparent breakdown.'),
        ),
      );
    }
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bill Breakdown',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text('Billing period: ${Formatters.date(_billingStart)} – ${Formatters.date(_billingEnd)}'),
            Text('Total units: ${Formatters.kwh(result.totalKwh)}'),
            const Divider(),
            ...result.slabs.map(
              (slab) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      slab.slabName,
                      style: theme.textTheme.labelLarge,
                    ),
                    Text(
                      '${slab.unitsInSlab.toStringAsFixed(2)} kWh × ${Formatters.currency(slab.ratePerKwh)} = ${Formatters.currency(slab.charge)}',
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),
            _amountRow(context, 'Energy charge', result.energyCharge),
            _amountRow(context, 'Fixed charge', result.fixedCharge),
            _amountRow(context, 'Additional charge',
                result.additionalCharges),
            _amountRow(context, 'Tax (${result.taxPercent.toStringAsFixed(1)}%)',
                result.taxAmount),
            const Divider(),
            _amountRow(context, 'Estimated total', result.totalBill,
                emphasize: true),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Save Estimated Bill'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amountRow(
    BuildContext context,
    String label,
    double amount, {
    bool emphasize = false,
  }) {
    final style = emphasize
        ? Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            )
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(Formatters.currency(amount), style: style),
        ],
      ),
    );
  }

  Widget _historyCard(BuildContext context) {
    if (_savedBills.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No saved bills yet.'),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Saved Bill History',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            ..._savedBills.take(8).map(
                  (bill) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: Text(
                      '${Formatters.currency(bill.actualBillAmount ?? bill.totalBill)} • ${bill.source == 'estimate' ? 'Estimated' : 'Actual'}',
                    ),
                    subtitle: Text(
                      '${Formatters.kwh(bill.unitsConsumed)} • ${Formatters.date(bill.billingPeriodEnd)}',
                    ),
                    onTap: () => _showSavedBill(bill),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSavedBill(BillRecord bill) async {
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
              'Saved Bill',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              'Period: ${Formatters.date(bill.billingPeriodStart)} – ${Formatters.date(bill.billingPeriodEnd)}',
            ),
            Text('Units: ${Formatters.kwh(bill.unitsConsumed)}'),
            Text('Energy: ${Formatters.currency(bill.energyCharges)}'),
            Text('Fixed: ${Formatters.currency(bill.fixedCharges)}'),
            Text('Additional: ${Formatters.currency(bill.additionalCharges)}'),
            Text('Tax: ${Formatters.currency(bill.taxes)}'),
            Text(
              'Total: ${Formatters.currency(bill.actualBillAmount ?? bill.totalBill)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (bill.breakdownJson != null)
              Text('Tariff breakdown saved',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
