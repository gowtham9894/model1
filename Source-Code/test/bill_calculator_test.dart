
import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/billing_settings.dart';
import 'package:home_management/data/storage/seed_data.dart';
import 'package:home_management/data/services/bill_calculator.dart';

void main() {
  const calculator = BillCalculator();

  final slabs = SeedData.defaultSlabs();

  const settings = BillingSettings(
    fixedCharge: 50,
    taxPercent: 5,
  );

  group('BillCalculator tests', () {
    test('calculates bill for 250 units', () {
      final result = calculator.calculate(
        totalKwh: 250,
        slabs: slabs,
        settings: settings,
      );

      expect(result.energyCharge, closeTo(1200, 0.001));
      expect(result.fixedCharge, 50);
      expect(result.taxAmount, closeTo(62.5, 0.001));
      expect(result.totalBill, closeTo(1312.5, 0.001));
      expect(result.activeSlabLabel, 'Slab 3 (201–400)');
      expect(result.headroomToNextSlab, 150);
    });

    test('calculates zero consumption', () {
      final result = calculator.calculate(
        totalKwh: 0,
        slabs: slabs,
        settings: settings,
      );

      expect(result.energyCharge, 0);
      expect(result.totalBill, closeTo(52.5, 0.001));
    });

    test('calculates exactly 100 units', () {
      final result = calculator.calculate(
        totalKwh: 100,
        slabs: slabs,
        settings: settings,
      );

      expect(result.energyCharge, 350);
      expect(result.headroomToNextSlab, 0);
    });

    test('calculates exactly 200 units', () {
      final result = calculator.calculate(
        totalKwh: 200,
        slabs: slabs,
        settings: settings,
      );

      expect(result.energyCharge, 850);
      expect(result.headroomToNextSlab, 0);
    });

    test('calculates above 400 units', () {
      final result = calculator.calculate(
        totalKwh: 450,
        slabs: slabs,
        settings: settings,
      );

      expect(result.energyCharge, 2700);
      expect(result.activeSlabLabel, 'Slab 4 (401+)');
      expect(result.headroomToNextSlab, isNull);
    });

    test('rejects negative consumption', () {
      expect(
        () => calculator.calculate(
          totalKwh: -10,
          slabs: slabs,
          settings: settings,
        ),
        throwsArgumentError,
      );
    });

    test('rejects invalid tariff configuration', () {
      expect(
        () => calculator.calculate(
          totalKwh: 100,
          slabs: [
            slabs[0],
            slabs[2],
            slabs[3],
          ],
          settings: settings,
        ),
        throwsArgumentError,
      );
    });
  });
}
