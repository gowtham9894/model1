import 'package:flutter/material.dart';

import '../../../data/models/appliance.dart';

class ApplianceFormSheet extends StatefulWidget {
  const ApplianceFormSheet({
    super.key,
    this.appliance,
  });

  final Appliance? appliance;

  @override
  State<ApplianceFormSheet> createState() => _ApplianceFormSheetState();
}

class _ApplianceFormSheetState extends State<ApplianceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _wattsController;
  late final TextEditingController _quantityController;
  late final TextEditingController _hoursController;
  late final TextEditingController _daysController;
  late ApplianceCategory _category;
  late bool _isEnabled;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final appliance = widget.appliance;
    _nameController = TextEditingController(text: appliance?.name ?? '');
    _wattsController =
        TextEditingController(text: appliance == null ? '' : appliance.watts.toStringAsFixed(0));
    _quantityController =
        TextEditingController(text: appliance?.quantity.toString() ?? '1');
    _hoursController =
        TextEditingController(text: appliance == null ? '' : appliance.dailyHours.toString());
    _daysController =
        TextEditingController(text: appliance?.daysPerMonth.toString() ?? '30');
    _category = appliance?.category ?? ApplianceCategory.other;
    _isEnabled = appliance?.isEnabled ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _wattsController.dispose();
    _quantityController.dispose();
    _hoursController.dispose();
    _daysController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _submitting = true);

    final watts = double.tryParse(_wattsController.text.trim());
    final quantity = int.tryParse(_quantityController.text.trim());
    final hours = double.tryParse(_hoursController.text.trim());
    final days = int.tryParse(_daysController.text.trim());
    if (watts == null || quantity == null || hours == null || days == null) {
      setState(() => _submitting = false);
      return;
    }

    final appliance = Appliance(
      id: widget.appliance?.id ?? '',
      name: _nameController.text.trim(),
      category: _category,
      watts: watts,
      quantity: quantity,
      dailyHours: hours,
      daysPerMonth: days,
      isEnabled: _isEnabled,
      createdAt: widget.appliance?.createdAt,
      updatedAt: widget.appliance?.updatedAt,
    );

    try {
      appliance.validate();
      if (!mounted) return;
      Navigator.of(context).pop(appliance);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Invalid argument(s): ', ''))),
      );
      setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                widget.appliance == null ? 'Add Appliance' : 'Edit Appliance',
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Appliance name',
                  prefixIcon: Icon(Icons.devices_outlined),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Enter an appliance name'
                        : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ApplianceCategory>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: ApplianceCategory.values
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = [
                    _numberField(
                      controller: _wattsController,
                      label: 'Wattage',
                      suffix: 'W',
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter watts greater than 0';
                        }
                        return null;
                      },
                    ),
                    _numberField(
                      controller: _quantityController,
                      label: 'Quantity',
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Quantity must be greater than 0';
                        }
                        return null;
                      },
                    ),
                  ];
                  if (constraints.maxWidth >= 540) {
                    return Row(
                      children: [
                        Expanded(child: fields[0]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[1]),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      fields[0],
                      const SizedBox(height: 12),
                      fields[1],
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final fields = [
                    _numberField(
                      controller: _hoursController,
                      label: 'Daily usage',
                      suffix: 'hours',
                      validator: (value) {
                        final parsed = double.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 0 || parsed > 24) {
                          return 'Use 0 to 24 hours';
                        }
                        return null;
                      },
                    ),
                    _numberField(
                      controller: _daysController,
                      label: 'Usage days',
                      suffix: 'days',
                      validator: (value) {
                        final parsed = int.tryParse(value?.trim() ?? '');
                        if (parsed == null || parsed < 1 || parsed > 31) {
                          return 'Use 1 to 31 days';
                        }
                        return null;
                      },
                    ),
                  ];
                  if (constraints.maxWidth >= 540) {
                    return Row(
                      children: [
                        Expanded(child: fields[0]),
                        const SizedBox(width: 12),
                        Expanded(child: fields[1]),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      fields[0],
                      const SizedBox(height: 12),
                      fields[1],
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active appliance'),
                subtitle: Text(_isEnabled
                    ? 'Included in consumption estimates'
                    : 'Excluded from consumption estimates'),
                value: _isEnabled,
                onChanged: (value) => setState(() => _isEnabled = value),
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
                  label: Text(widget.appliance == null
                      ? 'Add Appliance'
                      : 'Save Changes'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    String? suffix,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
      ),
      validator: validator,
    );
  }
}
