import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/appliance.dart';
import 'package:home_management/data/models/billing_settings.dart';
import 'package:home_management/data/models/energy_saving_recommendation.dart';
import 'package:home_management/data/models/meter_reading.dart';
import 'package:home_management/data/models/tariff_slab.dart';
import 'package:home_management/data/services/smart_savings_engine.dart';

void main() {
  const engine = SmartSavingsEngine();
  final now = DateTime(2026, 6, 15);

  const tariffs = <TariffSlab>[
    TariffSlab(
      id: 's1',
      label: 'Slab 1',
      minKwh: 0,
      maxKwh: 100,
      ratePerKwh: 3,
      fixedCharge: 10,
    ),
    TariffSlab(
      id: 's2',
      label: 'Slab 2',
      minKwh: 100,
      ratePerKwh: 6,
      fixedCharge: 10,
    ),
  ];

  test('calculates appliance energy savings transparently', () {
    const appliance = Appliance(
      id: 'fan',
      name: 'Ceiling Fan',
      category: ApplianceCategory.ceilingFan,
      watts: 100,
      quantity: 1,
      dailyHours: 8,
      daysPerMonth: 30,
    );

    final recommendations = engine.generate(
      now: now,
      appliances: const [appliance],
      readings: const [],
      tariffs: tariffs,
      settings: const BillingSettings(taxPercent: 0),
    );

    final item = recommendations
        .singleWhere((recommendation) => recommendation.applianceId == 'fan');
    expect(item.estimatedUnitsSaved, closeTo(3, 0.001));
    expect(item.estimatedMoneySaved, isNotNull);
    expect(item.assumptions, contains('100 W'));
    expect(item.assumptions, contains('30 usage days'));
  });

  test('does not invent money savings without tariff data', () {
    const appliance = Appliance(
      id: 'ac',
      name: 'Air Conditioner',
      category: ApplianceCategory.airConditioner,
      watts: 1500,
      quantity: 1,
      dailyHours: 6,
      daysPerMonth: 30,
    );

    final recommendations = engine.generate(
      now: now,
      appliances: const [appliance],
      readings: const [],
      tariffs: const [],
    );

    final item = recommendations
        .singleWhere((recommendation) => recommendation.applianceId == 'ac');
    expect(item.estimatedUnitsSaved, closeTo(45, 0.001));
    expect(item.estimatedMoneySaved, isNull);
  });

  test('prioritizes high-impact appliances and removes duplicates', () {
    const fan = Appliance(
      id: 'fan',
      name: 'Fan',
      category: ApplianceCategory.ceilingFan,
      watts: 75,
      quantity: 1,
      dailyHours: 8,
      daysPerMonth: 30,
    );
    const ac = Appliance(
      id: 'ac',
      name: 'Air Conditioner',
      category: ApplianceCategory.airConditioner,
      watts: 1500,
      quantity: 1,
      dailyHours: 8,
      daysPerMonth: 30,
    );

    final recommendations = engine.generate(
      now: now,
      appliances: const [fan, ac, ac],
      readings: const [],
      tariffs: tariffs,
    );
    final acItems = recommendations
        .where((recommendation) => recommendation.applianceId == 'ac');

    expect(acItems, hasLength(1));
    expect(recommendations.first.priority, 'high');
    expect(recommendations.first.estimatedUnitsSaved,
        greaterThan(recommendations.last.estimatedUnitsSaved));
  });

  test('uses latest meter consumption for a high-consumption review', () {
    const appliance = Appliance(
      id: 'fan',
      name: 'Fan',
      category: ApplianceCategory.ceilingFan,
      watts: 75,
      quantity: 1,
      dailyHours: 4,
      daysPerMonth: 30,
    );
    final reading = MeterReading(
      id: 'may',
      previousReading: 1000,
      currentReading: 1150,
      readingDate: DateTime(2026, 5, 31),
      billingPeriodStart: DateTime(2026, 5, 1),
      billingPeriodEnd: DateTime(2026, 5, 31),
    );

    final recommendations = engine.generate(
      now: now,
      appliances: const [appliance],
      readings: [reading],
      tariffs: const [],
    );

    expect(
      recommendations.any(
        (recommendation) =>
            recommendation.title == 'Review unusually high meter consumption',
      ),
      isTrue,
    );
  });

  test(
      'general setup recommendation appears only when no active appliances exist',
      () {
    final recommendations = engine.generate(
      now: now,
      appliances: const [],
      readings: const [],
      tariffs: const [],
    );

    expect(recommendations, hasLength(1));
    expect(recommendations.single.priority, 'low');
    expect(recommendations.single.estimatedUnitsSaved, 0);
  });

  test('completed and dismissed status persists in recommendation copies', () {
    final item = EnergySavingRecommendation(
      id: 'fan',
      title: 'Reduce Fan usage',
      description: 'Test recommendation',
      category: 'Appliance usage',
      estimatedUnitsSaved: 3,
      estimatedMoneySaved: 9,
      createdAt: now,
    );

    final completed = item.copyWith(isCompleted: true);
    final dismissed = item.copyWith(isDismissed: true);

    expect(completed.isCompleted, isTrue);
    expect(completed.isDismissed, isFalse);
    expect(dismissed.isDismissed, isTrue);
    expect(dismissed.isCompleted, isFalse);
  });

  test('progressive tariff difference is applied to estimated money savings',
      () {
    const ac = Appliance(
      id: 'ac',
      name: 'Air Conditioner',
      category: ApplianceCategory.airConditioner,
      watts: 2000,
      quantity: 1,
      dailyHours: 10,
      daysPerMonth: 30,
    );

    final recommendations = engine.generate(
      now: now,
      appliances: const [ac],
      readings: const [],
      tariffs: tariffs,
      settings: const BillingSettings(taxPercent: 0),
    );
    final item = recommendations.single;

    expect(item.estimatedUnitsSaved, closeTo(60, 0.001));
    expect(item.estimatedMoneySaved, greaterThan(0));
  });
}
