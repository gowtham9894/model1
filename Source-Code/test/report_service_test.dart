import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/appliance.dart';
import 'package:home_management/data/models/bill_record.dart';
import 'package:home_management/data/models/meter_reading.dart';
import 'package:home_management/features/reports/report_export_service.dart';
import 'package:home_management/features/reports/report_service.dart';

void main() {
  const fan = Appliance(
    id: 'fan',
    name: 'Ceiling Fan',
    category: ApplianceCategory.ceilingFan,
    watts: 75,
    quantity: 2,
    dailyHours: 8,
    daysPerMonth: 30,
  );
  const inactive = Appliance(
    id: 'heater',
    name: 'Water Heater',
    category: ApplianceCategory.waterHeater,
    watts: 2000,
    quantity: 1,
    dailyHours: 2,
    isEnabled: false,
  );

  final readings = [
    MeterReading(
      id: 'jan',
      previousReading: 1000,
      currentReading: 1100,
      readingDate: DateTime(2026, 1, 31),
      billingPeriodStart: DateTime(2026, 1, 1),
      billingPeriodEnd: DateTime(2026, 1, 31),
    ),
    MeterReading(
      id: 'feb',
      previousReading: 1100,
      currentReading: 1250,
      readingDate: DateTime(2026, 2, 28),
      billingPeriodStart: DateTime(2026, 2, 1),
      billingPeriodEnd: DateTime(2026, 2, 28),
    ),
  ];
  final bills = [
    BillRecord(
      id: 'jan-bill',
      billingPeriodStart: DateTime(2026, 1, 1),
      billingPeriodEnd: DateTime(2026, 1, 31),
      unitsConsumed: 100,
      energyCharges: 350,
      fixedCharges: 50,
      taxes: 20,
      totalBill: 420,
      tariffReference: 'test',
      calculationDate: DateTime(2026, 2, 1),
      actualBillAmount: 430,
      source: 'actual',
    ),
    BillRecord(
      id: 'feb-estimate',
      billingPeriodStart: DateTime(2026, 2, 1),
      billingPeriodEnd: DateTime(2026, 2, 28),
      unitsConsumed: 150,
      energyCharges: 525,
      fixedCharges: 50,
      taxes: 28.75,
      totalBill: 603.75,
      tariffReference: 'test',
      calculationDate: DateTime(2026, 2, 28),
      source: 'estimate',
    ),
  ];

  test('calculates consumption totals, averages, and month change', () {
    final report = const ReportService().build(
      now: DateTime(2026, 3, 1),
      periodStart: DateTime(2026, 1, 1),
      periodEnd: DateTime(2026, 3, 31),
      appliances: const [fan, inactive],
      readings: readings,
      history: const [],
      bills: bills,
      tariffs: const [],
    );

    expect(report.summary.totalConsumption, closeTo(250, 0.001));
    expect(report.summary.averageConsumption, closeTo(125, 0.001));
    expect(report.summary.highestConsumptionMonth, DateTime(2026, 2));
    expect(report.summary.lowestConsumptionMonth, DateTime(2026, 1));
    expect(report.summary.consumptionChangePercent, closeTo(50, 0.001));
  });

  test('separates actual and estimated bill records', () {
    final report = const ReportService().build(
      now: DateTime(2026, 3, 1),
      periodStart: DateTime(2026, 1, 1),
      periodEnd: DateTime(2026, 3, 31),
      appliances: const [fan],
      readings: readings,
      history: const [],
      bills: bills,
      tariffs: const [],
    );

    expect(report.summary.totalBills, 2);
    expect(report.summary.averageBill, closeTo(516.875, 0.001));
    expect(report.summary.highestBill, closeTo(603.75, 0.001));
    expect(report.summary.lowestBill, closeTo(430, 0.001));
    expect(report.bills[0].actualAmount, 430);
    expect(report.bills[0].estimatedAmount, isNull);
    expect(report.bills[1].actualAmount, isNull);
    expect(report.bills[1].estimatedAmount, closeTo(603.75, 0.001));
  });

  test(
      'aggregates active appliances by category and excludes inactive appliances',
      () {
    final report = const ReportService().build(
      now: DateTime(2026, 3, 1),
      periodStart: DateTime(2026, 1, 1),
      periodEnd: DateTime(2026, 3, 31),
      appliances: const [fan, inactive],
      readings: const [],
      history: const [],
      bills: const [],
      tariffs: const [],
    );

    expect(report.summary.registeredAppliances, 2);
    expect(report.summary.activeAppliances, 1);
    expect(report.summary.highestConsumer?.name, 'Ceiling Fan');
    expect(report.summary.lowestConsumer?.name, 'Ceiling Fan');
    expect(report.categories.single.category, ApplianceCategory.ceilingFan);
    expect(report.categories.single.estimatedKwh, closeTo(36, 0.001));
  });

  test('supports empty report data without invented values', () {
    final report = const ReportService().build(
      now: DateTime(2026, 3, 1),
      periodStart: DateTime(2026, 1, 1),
      periodEnd: DateTime(2026, 3, 31),
      appliances: const [],
      readings: const [],
      history: const [],
      bills: const [],
      tariffs: const [],
    );

    expect(report.summary.totalConsumption, 0);
    expect(report.summary.averageConsumption, isNull);
    expect(report.summary.highestConsumptionMonth, isNull);
    expect(report.summary.totalBills, 0);
    expect(report.consumption, hasLength(3));
    expect(report.consumption.every((item) => item.actualKwh == null), isTrue);
  });

  test('validates custom date ranges', () {
    expect(
      () => const ReportService().build(
        now: DateTime(2026, 3, 1),
        periodStart: DateTime(2026, 4, 1),
        periodEnd: DateTime(2026, 3, 31),
        appliances: const [],
        readings: const [],
        history: const [],
        bills: const [],
        tariffs: const [],
      ),
      throwsArgumentError,
    );
  });

  test('generates CSV and PDF exports', () async {
    final report = const ReportService().build(
      now: DateTime(2026, 3, 1),
      periodStart: DateTime(2026, 1, 1),
      periodEnd: DateTime(2026, 3, 31),
      appliances: const [fan],
      readings: readings,
      history: const [],
      bills: bills,
      tariffs: const [],
    );
    const exporter = ReportExportService();

    final csv = exporter.generateCsv(report);
    expect(csv, contains('PowerPlan Report'));
    expect(csv, contains('Monthly consumption'));
    expect(csv, contains('Actual kWh'));
    expect(csv, contains('2026-01'));

    final pdf = await exporter.generatePdf(report);
    expect(pdf, isNotEmpty);
    expect(pdf.first, 0x25);
  });
}
