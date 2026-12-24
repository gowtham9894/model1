import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/meter_reading.dart';
import 'package:home_management/features/meters/meter_reading_metrics.dart';

void main() {
  test('calculates units consumed for normal readings', () {
    expect(
      MeterReadingMetrics.calculateUnits(
        previousReading: 1250,
        currentReading: 1430,
        isMeterReset: false,
      ),
      180,
    );
  });

  test('calculates rollover units from current reading', () {
    expect(
      MeterReadingMetrics.calculateUnits(
        previousReading: 9999,
        currentReading: 180,
        isMeterReset: true,
      ),
      180,
    );
  });

  test('rejects invalid, future, and invalid-period readings', () {
    final now = DateTime.now();
    expect(
      MeterReading(
        id: 'negative',
        previousReading: -1,
        currentReading: 100,
        readingDate: now,
        billingPeriodStart: now,
        billingPeriodEnd: now,
      ).validate,
      throwsArgumentError,
    );
    expect(
      MeterReading(
        id: 'future',
        previousReading: 100,
        currentReading: 120,
        readingDate: now.add(const Duration(days: 1)),
        billingPeriodStart: now,
        billingPeriodEnd: now,
      ).validate,
      throwsArgumentError,
    );
    expect(
      MeterReading(
        id: 'period',
        previousReading: 100,
        currentReading: 120,
        readingDate: now,
        billingPeriodStart: now,
        billingPeriodEnd: now.subtract(const Duration(days: 1)),
      ).validate,
      throwsArgumentError,
    );
  });

  test('first reading requires an explicit baseline value', () {
    final first = MeterReading(
      id: 'first',
      previousReading: 1250,
      currentReading: 1430,
      readingDate: DateTime(2026, 1, 31),
      billingPeriodStart: DateTime(2026, 1, 1),
      billingPeriodEnd: DateTime(2026, 1, 31),
    );
    expect(first.validate, returnsNormally);
    expect(first.unitsConsumed, 180);
  });

  test('filters readings by date range', () {
    final readings = [
      MeterReading(
        id: 'one',
        previousReading: 100,
        currentReading: 150,
        readingDate: DateTime(2026, 1, 15),
        billingPeriodStart: DateTime(2026, 1, 1),
        billingPeriodEnd: DateTime(2026, 1, 31),
      ),
      MeterReading(
        id: 'two',
        previousReading: 150,
        currentReading: 220,
        readingDate: DateTime(2026, 2, 15),
        billingPeriodStart: DateTime(2026, 2, 1),
        billingPeriodEnd: DateTime(2026, 2, 28),
      ),
    ];
    final filtered = MeterReadingMetrics.filterByDate(
      readings,
      DateTime(2026, 2, 1),
      DateTime(2026, 2, 28),
    );
    expect(filtered, hasLength(1));
    expect(filtered.first.id, 'two');
  });
}
