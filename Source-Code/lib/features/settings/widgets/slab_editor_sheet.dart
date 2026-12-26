import 'package:flutter/material.dart';
import '../../../data/models/tariff_slab.dart';

/// Modal sheet for adding or editing a local tariff slab tier.
class SlabEditorSheet extends StatefulWidget {
  const SlabEditorSheet({super.key, this.tariff});

  final TariffSlab? tariff;

  @override
  State<SlabEditorSheet> createState() => _SlabEditorSheetState();
}

class _SlabEditorSheetState extends State<SlabEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _label;
  late final TextEditingController _provider;
  late final TextEditingController _region;
  late final TextEditingController _min;
  late final TextEditingController _max;
  late final TextEditingController _rate;
  late final TextEditingController _fixed;
  DateTime? _effectiveDate;
  DateTime? _expiryDate;
  String _method = 'progressive';

  @override
  void initState() {
    super.initState();
    final tariff = widget.tariff;
    _label = TextEditingController(text: tariff?.label ?? '');
    _provider = TextEditingController(text: tariff?.provider ?? '');
    _region = TextEditingController(text: tariff?.region ?? '');
    _min = TextEditingController(text: tariff?.minKwh.toStringAsFixed(0) ?? '');
    _max =
        TextEditingController(text: tariff?.maxKwh?.toStringAsFixed(0) ?? '');
    _rate = TextEditingController(text: tariff?.ratePerKwh.toString() ?? '');
    _fixed = TextEditingController(text: tariff?.fixedCharge.toString() ?? '0');
    _effectiveDate = tariff?.effectiveDate;
    _expiryDate = tariff?.expiryDate;
    _method = tariff?.calculationMethod ?? 'progressive';
  }

  @override
  void dispose() {
    _label.dispose();
    _provider.dispose();
    _region.dispose();
    _min.dispose();
    _max.dispose();
    _rate.dispose();
    _fixed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.tariff != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEditing ? 'Edit tariff slab' : 'Add tariff slab',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _label,
                decoration: const InputDecoration(labelText: 'Slab label'),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _provider,
                decoration: const InputDecoration(labelText: 'Provider'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _region,
                decoration: const InputDecoration(labelText: 'Region'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _min,
                      decoration:
                          const InputDecoration(labelText: 'Minimum kWh'),
                      keyboardType: TextInputType.number,
                      validator: _nonNegative,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _max,
                      decoration: const InputDecoration(
                        labelText: 'Maximum kWh (blank = unlimited)',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _rate,
                      decoration:
                          const InputDecoration(labelText: 'Rate per kWh'),
                      keyboardType: TextInputType.number,
                      validator: _nonNegative,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _fixed,
                      decoration:
                          const InputDecoration(labelText: 'Fixed charge'),
                      keyboardType: TextInputType.number,
                      validator: _nonNegative,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: _method,
                decoration:
                    const InputDecoration(labelText: 'Calculation method'),
                items: const [
                  DropdownMenuItem(
                    value: 'progressive',
                    child: Text('Progressive'),
                  ),
                  DropdownMenuItem(value: 'flat', child: Text('Flat')),
                ],
                onChanged: (value) =>
                    setState(() => _method = value ?? 'progressive'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickDate(true),
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text(_effectiveDate == null
                        ? 'Effective date'
                        : 'Effective: ${_effectiveDate!.day}/${_effectiveDate!.month}/${_effectiveDate!.year}'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickDate(false),
                    icon: const Icon(Icons.event_busy_outlined),
                    label: Text(_expiryDate == null
                        ? 'Expiry date'
                        : 'Expiry: ${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _save,
                  child: Text(isEditing ? 'Save tariff' : 'Add tariff'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _nonNegative(String? value) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || parsed < 0) return 'Enter a non-negative number';
    return null;
  }

  Future<void> _pickDate(bool effective) async {
    final now = DateTime.now();
    final value = await showDatePicker(
      context: context,
      initialDate: effective ? (_effectiveDate ?? now) : (_expiryDate ?? now),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (value == null) return;
    setState(() {
      if (effective) {
        _effectiveDate = value;
      } else {
        _expiryDate = value;
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_effectiveDate != null &&
        _expiryDate != null &&
        _expiryDate!.isBefore(_effectiveDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Expiry date cannot precede effective date.'),
        ),
      );
      return;
    }
    final maxText = _max.text.trim();
    final tariff = TariffSlab(
      id: widget.tariff?.id ?? '',
      label: _label.text.trim(),
      minKwh: double.parse(_min.text.trim()),
      maxKwh: maxText.isEmpty ? null : double.parse(maxText),
      ratePerKwh: double.parse(_rate.text.trim()),
      fixedCharge: double.parse(_fixed.text.trim()),
      provider: _provider.text.trim().isEmpty ? null : _provider.text.trim(),
      region: _region.text.trim().isEmpty ? null : _region.text.trim(),
      effectiveDate: _effectiveDate,
      expiryDate: _expiryDate,
      calculationMethod: _method,
    );
    Navigator.pop(context, tariff);
  }
}
