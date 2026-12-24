import 'dart:convert';

class BillRecord {
  const BillRecord({
    required this.id,
    required this.billingPeriodStart,
    required this.billingPeriodEnd,
    required this.unitsConsumed,
    required this.energyCharges,
    required this.fixedCharges,
    this.additionalCharges = 0,
    this.taxes = 0,
    required this.totalBill,
    required this.tariffReference,
    required this.calculationDate,
    this.actualBillAmount,
    this.breakdownJson,
    this.tariffVersion,
    this.source = 'estimate',
    this.additionalMetadata,
    this.duplicateKey,
  });

  final String id;
  final DateTime billingPeriodStart;
  final DateTime billingPeriodEnd;
  final double unitsConsumed;
  final double energyCharges;
  final double fixedCharges;
  final double additionalCharges;
  final double taxes;
  final double totalBill;
  final String tariffReference;
  final DateTime calculationDate;
  final double? actualBillAmount;
  final String? breakdownJson;
  final String? tariffVersion;
  final String source;
  final Map<String, dynamic>? additionalMetadata;
  final String? duplicateKey;

  void validate() {
    if (billingPeriodEnd.isBefore(billingPeriodStart)) {
      throw ArgumentError('Invalid billing period.');
    }
    for (final value in <double>[
      unitsConsumed,
      energyCharges,
      fixedCharges,
      additionalCharges,
      taxes,
      totalBill,
    ]) {
      if (!value.isFinite || value < 0) {
        throw ArgumentError('Bill amounts and units must be non-negative.');
      }
    }
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'billing_period_start': billingPeriodStart.toIso8601String(),
        'billing_period_end': billingPeriodEnd.toIso8601String(),
        'units_consumed': unitsConsumed,
        'energy_charges': energyCharges,
        'fixed_charges': fixedCharges,
        'additional_charges': additionalCharges,
        'taxes': taxes,
        'total_bill': totalBill,
        'tariff_reference': tariffReference,
        'calculation_date': calculationDate.toIso8601String(),
        'actual_bill_amount': actualBillAmount,
        'breakdown_json': breakdownJson,
        'tariff_version': tariffVersion,
        'source': source,
        'additional_metadata': additionalMetadata == null
            ? null
            : jsonEncode(additionalMetadata),
        'duplicate_key': duplicateKey,
      };

  factory BillRecord.fromMap(Map<String, Object?> map) => BillRecord(
        id: map['id'] as String,
        billingPeriodStart:
            DateTime.parse(map['billing_period_start'] as String),
        billingPeriodEnd: DateTime.parse(map['billing_period_end'] as String),
        unitsConsumed: (map['units_consumed'] as num).toDouble(),
        energyCharges: (map['energy_charges'] as num).toDouble(),
        fixedCharges: (map['fixed_charges'] as num).toDouble(),
        additionalCharges:
            (map['additional_charges'] as num?)?.toDouble() ?? 0,
        taxes: (map['taxes'] as num?)?.toDouble() ?? 0,
        totalBill: (map['total_bill'] as num).toDouble(),
        tariffReference: map['tariff_reference'] as String,
        calculationDate: DateTime.parse(map['calculation_date'] as String),
        actualBillAmount: (map['actual_bill_amount'] as num?)?.toDouble(),
        breakdownJson: map['breakdown_json'] as String?,
        tariffVersion: map['tariff_version'] as String?,
        source: map['source'] as String? ?? 'estimate',
        additionalMetadata: map['additional_metadata'] == null
            ? null
            : (jsonDecode(map['additional_metadata'] as String)
                as Map<String, dynamic>?),
        duplicateKey: map['duplicate_key'] as String?,
      );
}
