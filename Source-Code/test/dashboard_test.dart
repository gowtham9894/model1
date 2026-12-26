import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/features/dashboard/dashboard_data.dart';
import 'package:home_management/features/dashboard/widgets/monthly_consumption_chart.dart';
import 'package:home_management/data/models/appliance.dart';
import 'package:home_management/data/models/meter_reading.dart';
import 'package:home_management/data/models/tariff_slab.dart';

void main() {
  final now = DateTime(2026, 6, 15);

  test('dashboard data calculates appliance and meter summaries', () {
    const fan = Appliance(
      id: 'fan',
      name: 'Ceiling Fan',
      category: ApplianceCategory.ceilingFan,
      watts: 75,
      quantity: 2,
      dailyHours: 8,
    );
    const ac = Appliance(
      id: 'ac',
      name: 'Air Conditioner',
      category: ApplianceCategory.airConditioner,
      watts: 1500,
      quantity: 1,
      dailyHours: 6,
    );
    final readings = [
      MeterReading(
        id: 'may',
        previousReading: 1000,
        currentReading: 1125,
        readingDate: DateTime(2026, 5, 31),
        billingPeriodStart: DateTime(2026, 5, 1),
        billingPeriodEnd: DateTime(2026, 5, 31),
      ),
      MeterReading(
        id: 'jun',
        previousReading: 1125,
        currentReading: 1275,
        readingDate: now,
        billingPeriodStart: DateTime(2026, 6, 1),
        billingPeriodEnd: now,
      ),
    ];
    const tariffs = <TariffSlab>[
      TariffSlab(
        id: 's1',
        label: 'Slab 1',
        minKwh: 0,
        maxKwh: 100,
        ratePerKwh: 3.5,
        fixedCharge: 50,
      ),
      TariffSlab(
        id: 's2',
        label: 'Slab 2',
        minKwh: 100,
        ratePerKwh: 5,
        fixedCharge: 50,
      ),
    ];

    final data = DashboardDataBuilder.build(
      now: now,
      appliances: const [fan, ac],
      readings: readings,
      history: const [],
      tariffs: tariffs,
      bills: const [],
    );

    expect(data.registeredApplianceCount, 2);
    expect(data.applianceEstimateKwh, closeTo(306, 0.001));
    expect(data.highestAppliance?.name, 'Air Conditioner');
    expect(data.currentKwh, 150);
    expect(data.previousKwh, 125);
    expect(data.consumptionDifference, 25);
    expect(data.forecast.currentMonthForecastKwh, 300);
    expect(data.forecast.currentMonthBill, isNotNull);
    expect(data.monthlyConsumption, hasLength(2));
    expect(data.monthlyConsumption.first.isForecast, isFalse);
    expect(data.monthlyConsumption.last.isForecast, isTrue);
    expect(data.recommendations, isNotEmpty);
    expect(data.recommendations.length, lessThanOrEqualTo(3));
  });

  test('dashboard data handles empty records', () {
    final data = DashboardDataBuilder.build(
      now: now,
      appliances: const [],
      readings: const [],
      history: const [],
      tariffs: const [],
      bills: const [],
    );

    expect(data.currentKwh, 0);
    expect(data.previousKwh, 0);
    expect(data.highestAppliance, isNull);
    expect(data.forecast.currentMonthForecastKwh, isNull);
    expect(data.monthlyConsumption, isEmpty);
  });

  testWidgets('monthly consumption chart shows empty guidance', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MonthlyConsumptionChart(data: []),
        ),
      ),
    );

    expect(
      find.text('Add a meter reading to see consumption trends'),
      findsOneWidget,
    );
  });
}
