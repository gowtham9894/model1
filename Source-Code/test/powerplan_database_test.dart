import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/database/powerplan_database.dart';
import 'package:home_management/data/models/appliance.dart';
import 'package:home_management/data/models/bill_record.dart';
import 'package:home_management/data/models/consumption_history.dart';
import 'package:home_management/data/models/meter_reading.dart';
import 'package:home_management/data/models/tariff_slab.dart';
import 'package:home_management/data/models/energy_saving_recommendation.dart';
import 'package:home_management/data/repositories/appliance_repository.dart';
import 'package:home_management/data/repositories/bill_repository.dart';
import 'package:home_management/data/repositories/consumption_history_repository.dart';
import 'package:home_management/data/repositories/meter_reading_repository.dart';
import 'package:home_management/data/repositories/tariff_repository.dart';
import 'package:home_management/data/repositories/energy_saving_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  if (Platform.isWindows) {
    test(
      'native SQLite FFI is unavailable under Windows Application Control',
      () {},
      skip: 'Windows policy blocks loading the generated sqlite3.dll',
    );
    return;
  }

  sqfliteFfiInit();

  PowerPlanDatabase makeDatabase([String path = ':memory:']) =>
      PowerPlanDatabase(path: path, factory: databaseFactoryFfi);

  test('database initializes and appliance CRUD persists', () async {
    final database = makeDatabase();
    final repository = ApplianceRepository(database);

    final appliance = await repository.addAppliance(const Appliance(
      id: '',
      name: 'Office Computer',
      category: ApplianceCategory.computer,
      watts: 300,
      quantity: 1,
      dailyHours: 6,
      daysPerMonth: 30,
    ));

    expect(appliance.id, isNotEmpty);
    expect((await repository.getAllAppliances()).length, 1);

    final updated =
        await repository.updateAppliance(appliance.copyWith(watts: 250));
    expect(updated.watts, 250);
    expect((await repository.getApplianceById(updated.id))?.watts, 250);

    await repository.deleteAppliance(updated.id);
    expect(await repository.getAllAppliances(), isEmpty);
    await database.close();
  });

  test('appliance validation rejects invalid values', () async {
    const invalid = Appliance(
      id: 'invalid',
      name: '',
      category: ApplianceCategory.other,
      watts: 0,
      quantity: 0,
      dailyHours: 25,
      daysPerMonth: 32,
    );
    expect(invalid.validate, throwsArgumentError);
  });

  test('meter readings calculate units and validate rollover', () async {
    final database = makeDatabase();
    final repository = MeterReadingRepository(database);
    final start = DateTime(2026, 1, 1);
    final end = DateTime(2026, 1, 31);

    final reading = await repository.addReading(MeterReading(
      id: '',
      previousReading: 1000,
      currentReading: 1125,
      readingDate: end,
      billingPeriodStart: start,
      billingPeriodEnd: end,
    ));

    expect(reading.unitsConsumed, 125);
    expect(
      () => MeterReading(
        id: '',
        previousReading: 1125,
        currentReading: 1100,
        readingDate: end,
        billingPeriodStart: start,
        billingPeriodEnd: end,
      ).validate(),
      throwsArgumentError,
    );
    expect(
      (await repository.getReadingsByDateRange(start, end)).length,
      1,
    );
    await repository.deleteReading(reading.id);
    expect(await repository.getAllReadings(), isEmpty);
    await database.close();
  });

  test('tariffs validate and store progressive slabs', () async {
    final database = makeDatabase();
    final repository = TariffRepository(database);

    final slab = TariffSlab(
      id: 'test-slab',
      label: 'Test slab',
      minKwh: 0,
      maxKwh: 100,
      ratePerKwh: 3.5,
      fixedCharge: 50,
      provider: 'Test provider',
      region: 'Tamil Nadu',
      effectiveDate: DateTime(2026, 1, 1),
      expiryDate: DateTime(2026, 12, 31),
    );
    await repository.saveTariff(slab);
    expect((await repository.getTariffs()).length, 1);
    expect((await repository.getTariffs()).single.expiryDate,
        DateTime(2026, 12, 31));
    expect(await repository.getActiveTariff(DateTime(2026, 12, 30)), isNotNull);
    expect(await repository.getActiveTariff(DateTime(2027, 1, 1)), isNull);

    final invalid = slab.copyWith(maxKwh: 0);
    expect(invalid.validate, throwsArgumentError);
    await database.close();
  });

  test('bill records and consumption history persist', () async {
    final database = makeDatabase();
    final billRepository = BillRepository(database);
    final consumptionRepository = ConsumptionHistoryRepository(database);
    final start = DateTime(2026, 1, 1);
    final end = DateTime(2026, 1, 31);

    final bill = await billRepository.saveBill(BillRecord(
      id: '',
      billingPeriodStart: start,
      billingPeriodEnd: end,
      unitsConsumed: 125,
      energyCharges: 500,
      fixedCharges: 50,
      additionalCharges: 10,
      taxes: 28,
      totalBill: 588,
      tariffReference: 'test-slab',
      calculationDate: end,
    ));
    expect((await billRepository.getBillById(bill.id))?.totalBill, 588);

    final actual = await consumptionRepository.add(ConsumptionHistory(
      id: '',
      date: end,
      dailyConsumption: 4,
      monthlyConsumption: 125,
      source: 'meter',
    ));
    expect(actual.source, 'meter');
    expect((await consumptionRepository.getAll()).length, 1);
    await database.close();
  });

  test('recommendation completion and dismissal persist', () async {
    final database = makeDatabase();
    final repository = EnergySavingRepository(database);
    final recommendation = await repository.add(
      EnergySavingRecommendation(
        id: '',
        title: 'Reduce AC usage',
        description: 'Test recommendation',
        category: 'Air conditioning',
        estimatedUnitsSaved: 30,
        estimatedMoneySaved: 180,
        createdAt: DateTime(2026, 6, 1),
        reason: 'The AC is a high consumer.',
        suggestedAction: 'Reduce daily usage.',
        priority: 'high',
        assumptions: 'Reduces usage by one hour per day.',
      ),
    );

    await repository.updateStatus(
      recommendation.copyWith(isCompleted: true),
    );
    var saved = (await repository.getAll()).single;
    expect(saved.isCompleted, isTrue);

    await repository.updateStatus(
      saved.copyWith(isDismissed: true),
    );
    saved = (await repository.getAll()).single;
    expect(saved.isCompleted, isTrue);
    expect(saved.isDismissed, isTrue);
    await database.close();
  });

  test('sample data initializes once and database persists on reopen',
      () async {
    const path = 'powerplan_persistence_test.db';
    final factory = databaseFactoryFfi;
    await factory.deleteDatabase(path);

    final first = PowerPlanDatabase(path: path, factory: factory);
    await first.initializeSampleData();
    final applianceRepository = ApplianceRepository(first);
    expect((await applianceRepository.getAllAppliances()).length, 2);
    await first.close();

    final reopened = PowerPlanDatabase(path: path, factory: factory);
    await reopened.initializeSampleData();
    expect(
      (await ApplianceRepository(reopened).getAllAppliances()).length,
      2,
    );
    await reopened.deleteDatabase();
  });

  test('cleared databases do not reseed sample records', () async {
    const path = 'powerplan_clear_data_test.db';
    final factory = databaseFactoryFfi;
    await factory.deleteDatabase(path);

    final database = PowerPlanDatabase(path: path, factory: factory);
    await database.initializeSampleData();
    await database.deleteDatabase();
    await database.markSampleDataInitialized();
    await database.initializeSampleData();

    expect(await ApplianceRepository(database).getAllAppliances(), isEmpty);
    expect(await MeterReadingRepository(database).getAllReadings(), isEmpty);
    await database.deleteDatabase();
  });
}
