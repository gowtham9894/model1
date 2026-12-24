import 'package:flutter/material.dart';

import '../../../data/models/meter_reading.dart';
import '../meter_reading_metrics.dart';

class MeterReadingSheet extends StatefulWidget {
  const MeterReadingSheet({
    super.key,
    this.reading,
    this.previousReading,
  });

  final MeterReading? reading;
  final double? previousReading;

  @override
  State<MeterReadingSheet> createState() => _MeterReadingSheetState();
}

class _MeterReadingSheetState extends State<MeterReadingSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _previousController;
  late final TextEditingController _currentController;
  late final TextEditingController _notesController;
  late DateTime _readingDate;
  late DateTime _periodStart;
  late DateTime _periodEnd;
  late bool _isReset;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final reading = widget.reading;
    final previous = reading?.previousReading ?? widget.previousReading ?? 0;
    _previousController =
        TextEditingController(text: previous.toStringAsFixed(1));
    _currentController =
        TextEditingController(text: reading?.currentReading.toStringAsFixed(1) ?? '');
    _notesController = TextEditingController(text: reading?.note ?? '');
    _readingDate = reading?.readingDate ?? DateTime.now();
    _periodStart = reading?.billingPeriodStart ??
        DateTime(DateTime.now().year, DateTime.now().month, 1);
    _periodEnd = reading?.billingPeriodEnd ??
        DateTime(DateTime.now().year, DateTime.now().month + 1, 0);
    _isReset = reading?.isMeterReset ?? false;
  }

  @override
  void dispose() {
    _previousController.dispose();
    _currentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool readingDate) async {
    final initial = readingDate
        ? _readingDate
        : (_periodStart.isAfter(_periodEnd) ? _periodEnd : _periodStart);
    final result = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: readingDate ? DateTime.now() : DateTime(2100),
    );
    if (result == null) return;
    setState(() {
      if (readingDate) {
        _readingDate = result;
      }
    });
  }

  Future<void> _pickPeriod(bool start) async {
    final initial = start ? _periodStart : _periodEnd;
    final result = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (result == null) return;
    setState(() {
      if (start) {
        _periodStart = result;
      } else {
        _periodEnd = result;
      }
    });
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    final previous = double.tryParse(_previousController.text.trim());
    final current = double.tryParse(_currentController.text.trim());
    if (previous == null || current == null) {
      setState(() => _submitting = false);
      return;
    }

    final reading = MeterReading(
      id: widget.reading?.id ?? '',
      previousReading: previous,
      currentReading: current,
      readingDate: _readingDate,
      billingPeriodStart: _periodStart,
      billingPeriodEnd: _periodEnd,
      note: _notesController.text.trim(),
      isMeterReset: _isReset,
      createdAt: widget.reading?.createdAt,
    );

    try {
      reading.validate();
      if (!mounted) return;
      Navigator.of(context).pop(reading);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Invalid argument(s): ', ''),
          ),
        ),
      );
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final previous = double.tryParse(_previousController.text) ?? 0;
    final current = double.tryParse(_currentController.text) ?? 0;
    final units = MeterReadingMetrics.calculateUnits(
      previousReading: previous,
      currentReading: current,
      isMeterReset: _isReset,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.reading == null ? 'Add Meter Reading' : 'Edit Meter Reading',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final previousField = TextFormField(
                    controller: _previousController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Previous reading',
                      suffixText: 'kWh',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'Enter a valid previous reading';
                      }
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  );
                  final currentField = TextFormField(
                    controller: _currentController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Current reading',
                      suffixText: 'kWh',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed < 0) {
                        return 'Enter a valid current reading';
                      }
                      return null;
                    },
                    onChanged: (_) => setState(() {}),
                  );
                  if (constraints.maxWidth >= 540) {
                    return Row(
                      children: [
                        Expanded(child: previousField),
                        const SizedBox(width: 12),
                        Expanded(child: currentField),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      previousField,
                      const SizedBox(height: 12),
                      currentField,
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bolt_outlined),
                  title: const Text('Units consumed'),
                  subtitle: Text(
                    '${units.toStringAsFixed(1)} kWh',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Reading date'),
                subtitle: Text(
                  '${_readingDate.day}/${_readingDate.month}/${_readingDate.year}',
                ),
                trailing: const Icon(Icons.calendar_month_outlined),
                onTap: () => _pickDate(true),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final startTile = ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Period start'),
                    subtitle: Text(
                      '${_periodStart.day}/${_periodStart.month}/${_periodStart.year}',
                    ),
                    trailing: const Icon(Icons.calendar_today_outlined),
                    onTap: () => _pickPeriod(true),
                  );
                  final endTile = ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Period end'),
                    subtitle: Text(
                      '${_periodEnd.day}/${_periodEnd.month}/${_periodEnd.year}',
                    ),
                    trailing: const Icon(Icons.event_outlined),
                    onTap: () => _pickPeriod(false),
                  );
                  if (constraints.maxWidth >= 540) {
                    return Row(
                      children: [
                        Expanded(child: startTile),
                        Expanded(child: endTile),
                      ],
                    );
                  }
                  return Column(
                    children: [startTile, endTile],
                  );
                },
              ),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Meter rollover/reset'),
                subtitle: const Text(
                  'Use only when the meter resets and units are not a normal difference.',
                ),
                value: _isReset,
                onChanged: (value) => setState(() => _isReset = value),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(widget.reading == null
                      ? 'Save Reading'
                      : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
