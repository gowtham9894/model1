import '../../data/models/appliance.dart';
import '../../data/models/billing_settings.dart';
import '../../data/models/bill_record.dart';
import '../../data/models/consumption_history.dart';
import '../../data/models/meter_reading.dart';
import '../../data/models/tariff_slab.dart';
import '../../data/services/bill_calculator.dart';

class MonthlyConsumption {
  const MonthlyConsumption({
    required this.month,
    required this.kwh,
  });

  final DateTime month;
  final double kwh;
}

class DashboardData {
  const DashboardData({
    required this.currentKwh,
    required this.previousKwh,
    required this.applianceEstimateKwh,
    required this.registeredApplianceCount,
    required this.highestAppliance,
    required this.monthlyConsumption,
    required this.estimatedBill,
    required this.actualBill,
    required this.recentReadings,
  });

  final double currentKwh;
  final double previousKwh;
  final double applianceEstimateKwh;
  final int registeredApplianceCount;
  final Appliance? highestAppliance;
  final List<MonthlyConsumption> monthlyConsumption;
  final BillEstimate? estimatedBill;
  final BillRecord? actualBill;
  final List<MeterReading> recentReadings;

  double get consumptionDifference => currentKwh - previousKwh;
}

abstract final class DashboardDataBuilder {
  static DashboardData build({
    required DateTime now,
    required List<Appliance> appliances,
    required List<MeterReading> readings,
    required List<ConsumptionHistory> history,
    required List<TariffSlab> tariffs,
    required List<BillRecord> bills,
  }) {
    final activeAppliances =
        appliances.where((appliance) => appliance.isEnabled).toList();
    final applianceEstimate = activeAppliances.fold<double>(
      0,
      (total, appliance) => total + appliance.monthlyKwh,
    );
    Appliance? highest;
    if (activeAppliances.isNotEmpty) {
      highest = activeAppliances.reduce(
        (a, b) => a.monthlyKwh >= b.monthlyKwh ? a : b,
      );
    }

    final currentMonth = DateTime(now.year, now.month);
    final previousMonth = DateTime(now.year, now.month - 1);
    final monthly = <MonthlyConsumption>[];

    for (var offset = 5; offset >= 0; offset--) {
      final month = DateTime(now.year, now.month - offset);
      final readingKwh = readings
          .where((reading) =>
              reading.readingDate.year == month.year &&
              reading.readingDate.month == month.month)
          .fold<double>(0, (total, reading) => total + reading.unitsConsumed);
      final meterHasData = readings.any((reading) =>
          reading.readingDate.year == month.year &&
          reading.readingDate.month == month.month);

      double kwh = readingKwh;
      if (!meterHasData) {
        kwh = history
            .where((record) =>
                record.source == 'meter' &&
                record.date.year == month.year &&
                record.date.month == month.month)
            .fold<double>(
              0,
              (total, record) => total + record.monthlyConsumption,
            );
      }
      monthly.add(MonthlyConsumption(month: month, kwh: kwh));
    }

    double currentKwh = monthly
        .firstWhere(
          (item) =>
              item.month.year == currentMonth.year &&
              item.month.month == currentMonth.month,
          orElse: () => MonthlyConsumption(month: currentMonth, kwh: 0),
        )
        .kwh;
    if (currentKwh == 0) {
      currentKwh = applianceEstimate;
    }

    double previousKwh = monthly
        .firstWhere(
          (item) =>
              item.month.year == previousMonth.year &&
              item.month.month == previousMonth.month,
          orElse: () => MonthlyConsumption(month: previousMonth, kwh: 0),
        )
        .kwh;

    BillEstimate? estimate;
    if (tariffs.isNotEmpty) {
      try {
        final fixedCharge = tariffs
            .map((tariff) => tariff.fixedCharge)
            .fold<double>(0, (best, charge) => charge > best ? charge : best);
        estimate = const BillCalculator().calculate(
          totalKwh: currentKwh,
          slabs: tariffs,
          settings: BillingSettings(fixedCharge: fixedCharge),
        );
      } catch (_) {
        estimate = null;
      }
    }

    BillRecord? actual;
    if (bills.isNotEmpty) {
      final ordered = [...bills]
        ..sort(
          (a, b) => b.billingPeriodEnd.compareTo(a.billingPeriodEnd),
        );
      actual = ordered.first;
    }

    final orderedReadings = [...readings]
      ..sort((a, b) => b.readingDate.compareTo(a.readingDate));

    return DashboardData(
      currentKwh: currentKwh,
      previousKwh: previousKwh,
      applianceEstimateKwh: applianceEstimate,
      registeredApplianceCount: appliances.length,
      highestAppliance: highest,
      monthlyConsumption: monthly,
      estimatedBill: estimate,
      actualBill: actual,
      recentReadings: orderedReadings.take(6).toList(),
    );
  }
}
