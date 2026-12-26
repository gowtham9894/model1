import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/bill_record.dart';
import 'package:home_management/data/models/billing_settings.dart';
import 'package:home_management/data/models/consumption_history.dart';
import 'package:home_management/data/models/meter_reading.dart';
import 'package:home_management/data/models/tariff_slab.dart';
import 'package:home_management/data/services/forecast_engine.dart';

void main() {
  const engine = ForecastEngine();
  const tariffs = <TariffSlab>[
    TariffSlab(
      id: 'tier-1',
      label: 'First 100',
      minKwh: 0,
      maxKwh: 100,
      ratePerKwh: 1,
      fixedCharge: 10,
    ),
    TariffSlab(
      id: 'tier-2',
      label: 'Above 100',
      minKwh: 100,
      ratePerKwh: 2,
      fixedCharge: 10,
    ),
  ];

  MeterReading reading({
    required String id,
    required DateTime start,
    required DateTime end,
    required double units,
  }) =>
      MeterReading(
        id: id,
        previousReading: 0,
        currentReading: units,
        readingDate: end,
        billingPeriodStart: start,
        billingPeriodEnd: end,
      );

  ForecastResult run({
    required DateTime now,
    List<MeterReading> readings = const [],
    List<ConsumptionHistory> history = const [],
    List<BillRecord> bills = const [],
    List<TariffSlab> tariffSlabs = tariffs,
    BillingSettings settings = const BillingSettings(
      fixedCharge: 20,
      taxPercent: 10,
    ),
  }) =>
      engine.forecast(
        now: now,
        readings: readings,
        consumptionHistory: history,
        bills: bills,
        tariffs: tariffSlabs,
        settings: settings,
      );

  test('projects current-month usage from observed meter-period data', () {
    final result = run(
      now: DateTime(2026, 6, 16),
      readings: [
        reading(
          id: 'june',
          start: DateTime(2026, 6, 1),
          end: DateTime(2026, 6, 15),
          units: 150,
        ),
      ],
    );

    expect(result.currentMonthObservedKwh, 150);
    expect(result.currentMonthObservedDays, 15);
    expect(result.currentMonthForecastKwh, 300);
    expect(result.currentMonthObservedThrough, DateTime(2026, 6, 15));
    expect(result.forecastConsumption.single.isForecast, isTrue);
    expect(result.confidence, ForecastConfidence.low);
    expect(result.explanation.join(' '), contains('300.0 kWh'));
  });

  test('averages completed months and detects increasing consumption', () {
    final result = run(
      now: DateTime(2026, 6, 15),
      readings: [
        reading(
          id: 'april',
          start: DateTime(2026, 4, 1),
          end: DateTime(2026, 4, 30),
          units: 100,
        ),
        reading(
          id: 'may',
          start: DateTime(2026, 5, 1),
          end: DateTime(2026, 5, 31),
          units: 140,
        ),
      ],
    );

    expect(result.completedHistoryMonths, 2);
    expect(result.averageMonthlyKwh, 120);
    expect(result.nextMonthKwh, 120);
    expect(result.nextThreeMonthsKwh, 360);
    expect(result.trend, ConsumptionTrend.increasing);
    expect(result.confidence, ForecastConfidence.moderate);
    expect(result.historicalConsumption, hasLength(2));
  });

  test('distributes irregular billing periods across calendar months', () {
    final result = run(
      now: DateTime(2026, 5, 15),
      readings: [
        reading(
          id: 'irregular',
          start: DateTime(2026, 4, 16),
          end: DateTime(2026, 5, 15),
          units: 300,
        ),
      ],
    );

    expect(result.currentMonthObservedKwh, 150);
    expect(result.currentMonthForecastKwh, 310);
    expect(result.completedHistoryMonths, 0);
    expect(result.canForecastNextMonth, isFalse);
  });

  test('does not mix appliance estimates or double-count meter history', () {
    final result = run(
      now: DateTime(2026, 6, 16),
      readings: [
        reading(
          id: 'june',
          start: DateTime(2026, 6, 1),
          end: DateTime(2026, 6, 15),
          units: 150,
        ),
      ],
      history: [
        ConsumptionHistory(
          id: 'meter-may',
          date: DateTime(2026, 5, 31),
          dailyConsumption: 0,
          monthlyConsumption: 100,
          source: 'meter',
        ),
        ConsumptionHistory(
          id: 'duplicate-meter',
          date: DateTime(2026, 6, 15),
          dailyConsumption: 0,
          monthlyConsumption: 999,
          source: 'meter',
        ),
        ConsumptionHistory(
          id: 'appliance-estimate',
          date: DateTime(2026, 6, 15),
          dailyConsumption: 10,
          monthlyConsumption: 300,
          source: 'appliance_estimate',
        ),
      ],
    );

    expect(result.currentMonthObservedKwh, 150);
    expect(result.currentMonthForecastKwh, 300);
    expect(result.completedHistoryMonths, 1);
  });

  test('requires enough history before forecasting future months', () {
    final result = run(
      now: DateTime(2026, 6, 15),
      readings: [
        reading(
          id: 'may',
          start: DateTime(2026, 5, 1),
          end: DateTime(2026, 5, 31),
          units: 120,
        ),
      ],
    );

    expect(result.averageMonthlyKwh, 120);
    expect(result.confidence, ForecastConfidence.low);
    expect(result.nextMonthKwh, isNull);
    expect(result.nextThreeMonthsKwh, isNull);
    expect(result.explanation.join(' '), contains('only one completed month'));
  });

  test('uses configured progressive tariff, fixed charge, and tax', () {
    final result = run(
      now: DateTime(2026, 6, 16),
      readings: [
        reading(
          id: 'june',
          start: DateTime(2026, 6, 1),
          end: DateTime(2026, 6, 15),
          units: 120,
        ),
      ],
    );

    // 120 projected kWh: 100 * 1 + 20 * 2, plus 20 fixed and 10% tax.
    expect(result.currentMonthForecastKwh, 240);
    expect(result.currentMonthBill, 440);
  });

  test('warns when tariff is missing or not effective yet', () {
    final noTariff = run(
      now: DateTime(2026, 6, 16),
      readings: [
        reading(
          id: 'june',
          start: DateTime(2026, 6, 1),
          end: DateTime(2026, 6, 15),
          units: 150,
        ),
      ],
      tariffSlabs: const [],
    );
    final futureTariff = run(
      now: DateTime(2026, 6, 16),
      readings: [
        reading(
          id: 'june',
          start: DateTime(2026, 6, 1),
          end: DateTime(2026, 6, 15),
          units: 150,
        ),
      ],
      tariffSlabs: tariffs
          .map((slab) => slab.copyWith(effectiveDate: DateTime(2026, 7, 1)))
          .toList(),
    );
    final expiredTariff = run(
      now: DateTime(2026, 6, 16),
      readings: [
        reading(
          id: 'june',
          start: DateTime(2026, 6, 1),
          end: DateTime(2026, 6, 15),
          units: 150,
        ),
      ],
      tariffSlabs: tariffs
          .map(
            (slab) => slab.copyWith(
              effectiveDate: DateTime(2025, 1, 1),
              expiryDate: DateTime(2025, 12, 31),
            ),
          )
          .toList(),
    );

    expect(noTariff.currentMonthForecastKwh, isNotNull);
    expect(noTariff.currentMonthBill, isNull);
    expect(noTariff.tariffWarning, contains('No active tariff'));
    expect(futureTariff.currentMonthBill, isNull);
    expect(futureTariff.tariffWarning, contains('not effective until'));
    expect(expiredTariff.currentMonthBill, isNull);
    expect(expiredTariff.tariffWarning, contains('expired on'));
  });

  test('uses saved bill consumption only as historical fallback', () {
    final bill = BillRecord(
      id: 'may-bill',
      billingPeriodStart: DateTime(2026, 5, 1),
      billingPeriodEnd: DateTime(2026, 5, 31),
      unitsConsumed: 180,
      energyCharges: 180,
      fixedCharges: 20,
      totalBill: 200,
      tariffReference: 'tier-1',
      calculationDate: DateTime(2026, 6, 1),
      actualBillAmount: 205,
      source: 'actual',
    );
    final result = run(
      now: DateTime(2026, 6, 16),
      bills: [bill],
    );

    expect(result.previousMonthKwh, 180);
    expect(result.previousMonthBill, 205);
    expect(result.previousMonthBillSource, 'actual');
    expect(result.completedHistoryMonths, 1);
    expect(result.currentMonthForecastKwh, isNull);
  });

  test('keeps missing data unavailable rather than using appliance estimates',
      () {
    final result = run(
      now: DateTime(2026, 6, 16),
      history: [
        ConsumptionHistory(
          id: 'appliance',
          date: DateTime(2026, 6, 15),
          dailyConsumption: 10,
          monthlyConsumption: 300,
          source: 'appliance_estimate',
        ),
      ],
    );

    expect(result.currentMonthObservedKwh, isNull);
    expect(result.currentMonthForecastKwh, isNull);
    expect(result.confidence, ForecastConfidence.insufficient);
    expect(result.trend, ConsumptionTrend.unavailable);
  });
}
