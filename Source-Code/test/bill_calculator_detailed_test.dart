import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/bill_record.dart';
import 'package:home_management/data/models/tariff_slab.dart';
import 'package:home_management/data/services/bill_calculator.dart';

void main() {
  const illustrative = <TariffSlab>[
    TariffSlab(
      id: 'test-s1',
      label: 'Slab 1',
      minKwh: 0,
      maxKwh: 100,
      ratePerKwh: 1,
    ),
    TariffSlab(
      id: 'test-s2',
      label: 'Slab 2',
      minKwh: 100,
      maxKwh: 200,
      ratePerKwh: 2,
    ),
    TariffSlab(
      id: 'test-s3',
      label: 'Slab 3',
      minKwh: 200,
      ratePerKwh: 3,
    ),
  ];

  test('progressive tariff calculates illustrative 250 kWh exactly', () {
    final result = const BillCalculator().calculateDetailed(
      totalKwh: 250,
      slabs: illustrative,
    );
    expect(result.slabs.map((slab) => slab.unitsInSlab),
        [100, 100, 50]);
    expect(result.energyCharge, 450);
  });

  test('slab boundaries are transparent', () {
    final atBoundary = const BillCalculator().calculateDetailed(
      totalKwh: 100,
      slabs: illustrative,
    );
    expect(atBoundary.energyCharge, 100);
    expect(atBoundary.slabs, hasLength(1));
  });

  test('zero consumption applies fixed charge only', () {
    final withFixed = [
      for (final slab in illustrative)
        slab.copyWith(fixedCharge: 50),
    ];
    final result = const BillCalculator().calculateDetailed(
      totalKwh: 0,
      slabs: withFixed,
    );
    expect(result.energyCharge, 0);
    expect(result.fixedCharge, 50);
    expect(result.totalBill, 50);
  });

  test('additional charges and tax are applied consistently', () {
    final result = const BillCalculator().calculateDetailed(
      totalKwh: 250,
      slabs: illustrative,
      additionalCharges: 25,
      taxPercent: 10,
    );
    expect(result.energyCharge, 450);
    expect(result.additionalCharges, 25);
    expect(result.taxAmount, 47.5);
    expect(result.totalBill, 522.5);
  });

  test('flat tariff and rounding are supported', () {
    const flat = <TariffSlab>[
      TariffSlab(
        id: 'flat',
        label: 'Flat tariff',
        minKwh: 0,
        ratePerKwh: 1.005,
        fixedCharge: 10,
        calculationMethod: 'flat',
      ),
    ];
    final result = const BillCalculator().calculateDetailed(
      totalKwh: 100,
      slabs: flat,
      taxPercent: 5,
    );
    expect(result.energyCharge, 100.5);
    expect(result.fixedCharge, 10);
    expect(result.taxAmount, 5.53);
    expect(result.totalBill, 116.03);
  });

  test('missing tariff and unsupported method are rejected', () {
    expect(
      () => const BillCalculator().calculateDetailed(
        totalKwh: 100,
        slabs: const [],
      ),
      throwsStateError,
    );
    const unsupported = <TariffSlab>[
      TariffSlab(
        id: 'unknown',
        label: 'Unknown',
        minKwh: 0,
        ratePerKwh: 1,
        calculationMethod: 'unknown',
      ),
    ];
    expect(
      () => const BillCalculator().calculateDetailed(
        totalKwh: 100,
        slabs: unsupported,
      ),
      throwsArgumentError,
    );
  });

  test('bill record preserves estimated versus actual classification', () {
    final bill = BillRecord(
      id: 'bill-1',
      billingPeriodStart: DateTime(2026, 1, 1),
      billingPeriodEnd: DateTime(2026, 1, 31),
      unitsConsumed: 250,
      energyCharges: 450,
      fixedCharges: 50,
      additionalCharges: 25,
      taxes: 52.5,
      totalBill: 577.5,
      tariffReference: 'test-s1,test-s2,test-s3',
      tariffVersion: 'test-version',
      calculationDate: DateTime(2026, 2, 1),
      source: 'estimate',
      breakdownJson: '[]',
      duplicateKey: 'test-duplicate',
    );
    final restored = BillRecord.fromMap(bill.toMap());
    expect(restored.source, 'estimate');
    expect(restored.tariffVersion, 'test-version');
    expect(restored.breakdownJson, '[]');
  });
}
