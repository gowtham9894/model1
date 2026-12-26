import '../../data/models/appliance.dart';
import '../../data/models/bill_record.dart';
import '../../data/models/billing_settings.dart';
import '../../data/models/consumption_history.dart';
import '../../data/models/meter_reading.dart';
import '../../data/models/tariff_slab.dart';
import '../../data/services/forecast_engine.dart';
import 'report_models.dart';

class ReportService {
  const ReportService();

  ReportsAnalytics build({
    required DateTime now,
    required DateTime periodStart,
    required DateTime periodEnd,
    required List<Appliance> appliances,
    required List<MeterReading> readings,
    required List<ConsumptionHistory> history,
    required List<BillRecord> bills,
    required List<TariffSlab> tariffs,
    BillingSettings settings = const BillingSettings(),
  }) {
    final start = DateTime(periodStart.year, periodStart.month, 1);
    final end = DateTime(periodEnd.year, periodEnd.month + 1, 0);
    if (end.isBefore(start)) {
      throw ArgumentError('The report end date cannot precede the start date.');
    }

    final consumptionByMonth = <DateTime, double>{};
    final consumptionSourceMonths = <DateTime>{};

    for (final reading in readings) {
      if (reading.readingDate.isAfter(end)) continue;
      final readingStart = DateTime(reading.billingPeriodStart.year,
          reading.billingPeriodStart.month, reading.billingPeriodStart.day);
      final readingEnd = DateTime(reading.billingPeriodEnd.year,
          reading.billingPeriodEnd.month, reading.billingPeriodEnd.day);
      if (readingEnd.isBefore(start) || readingStart.isAfter(end)) continue;
      final periodDays = readingEnd.difference(readingStart).inDays + 1;
      var month = DateTime(
        readingStart.year,
        readingStart.month,
      );
      final finalMonth = DateTime(readingEnd.year, readingEnd.month);
      while (!month.isAfter(finalMonth)) {
        final monthStart = month.isBefore(start) ? start : month;
        final monthEnd = DateTime(month.year, month.month + 1, 0).isAfter(end)
            ? end
            : DateTime(month.year, month.month + 1, 0);
        final overlapStart =
            readingStart.isAfter(monthStart) ? readingStart : monthStart;
        final overlapEnd =
            readingEnd.isBefore(monthEnd) ? readingEnd : monthEnd;
        if (!overlapEnd.isBefore(overlapStart)) {
          final overlapDays = overlapEnd.difference(overlapStart).inDays + 1;
          consumptionByMonth.update(
            month,
            (value) => value + reading.unitsConsumed * overlapDays / periodDays,
            ifAbsent: () => reading.unitsConsumed * overlapDays / periodDays,
          );
          consumptionSourceMonths.add(month);
        }
        month = DateTime(month.year, month.month + 1);
      }
    }

    for (final record in history.where((item) => item.source == 'meter')) {
      final month = DateTime(record.date.year, record.date.month);
      if (month.isBefore(start) ||
          month.isAfter(end) ||
          consumptionSourceMonths.contains(month)) {
        continue;
      }
      if (record.monthlyConsumption > 0) {
        consumptionByMonth[month] = record.monthlyConsumption;
        consumptionSourceMonths.add(month);
      }
    }

    final months = _monthsBetween(start, end);
    final forecast = const ForecastEngine().forecast(
      now: now,
      readings: readings,
      consumptionHistory: history,
      bills: bills,
      tariffs: tariffs,
      settings: settings,
    );
    final forecastByMonth = {
      for (final point in forecast.forecastConsumption)
        DateTime(point.month.year, point.month.month): point.value,
    };
    final consumption = months
        .map(
          (month) => MonthlyConsumptionReport(
            month: month,
            actualKwh: consumptionSourceMonths.contains(month)
                ? consumptionByMonth[month]
                : null,
            forecastKwh: forecastByMonth[month],
          ),
        )
        .toList();

    final billByMonth = <DateTime, MonthlyBillReport>{};
    for (final bill in bills) {
      final month =
          DateTime(bill.billingPeriodEnd.year, bill.billingPeriodEnd.month);
      if (month.isBefore(start) || month.isAfter(end)) continue;
      final amount = bill.actualBillAmount ?? bill.totalBill;
      final existing = billByMonth[month];
      if (existing == null ||
          bill.billingPeriodEnd.isAfter(
            DateTime(existing.month.year, existing.month.month + 1, 0),
          )) {
        billByMonth[month] = MonthlyBillReport(
          month: month,
          actualAmount:
              bill.actualBillAmount != null && bill.source != 'estimate'
                  ? amount
                  : null,
          estimatedAmount: bill.source == 'estimate' ? bill.totalBill : null,
        );
      }
    }

    final billReports = months
        .map(
          (month) =>
              billByMonth[month] ??
              MonthlyBillReport(
                month: month,
                actualAmount: null,
                estimatedAmount: null,
              ),
        )
        .toList();

    final actualValues = consumption
        .where((item) => item.actualKwh != null)
        .map((item) => item.actualKwh!)
        .toList();
    final averageConsumption = actualValues.isEmpty
        ? null
        : actualValues.reduce((a, b) => a + b) / actualValues.length;
    final consumptionTotal = actualValues.fold<double>(0, (a, b) => a + b);
    final consumptionEntries =
        consumption.where((item) => item.actualKwh != null).toList();
    DateTime? highestMonth;
    DateTime? lowestMonth;
    if (consumptionEntries.isNotEmpty) {
      final highest = consumptionEntries.reduce(
        (a, b) => a.actualKwh! >= b.actualKwh! ? a : b,
      );
      final lowest = consumptionEntries.reduce(
        (a, b) => a.actualKwh! <= b.actualKwh! ? a : b,
      );
      highestMonth = highest.month;
      lowestMonth = lowest.month;
    }
    double? consumptionChange;
    if (consumptionEntries.length >= 2) {
      final first = consumptionEntries.first.actualKwh!;
      final last = consumptionEntries.last.actualKwh!;
      if (first != 0) {
        consumptionChange = (last - first) / first * 100;
      }
    }

    final recordedBills = bills.where((bill) {
      final month =
          DateTime(bill.billingPeriodEnd.year, bill.billingPeriodEnd.month);
      return !month.isBefore(start) && !month.isAfter(end);
    }).toList();
    final billAmounts = recordedBills
        .map((bill) => bill.actualBillAmount ?? bill.totalBill)
        .toList();
    final averageBill = billAmounts.isEmpty
        ? null
        : billAmounts.reduce((a, b) => a + b) / billAmounts.length;
    final totalCharges = billAmounts.fold<double>(0, (a, b) => a + b);
    final highestBill = billAmounts.isEmpty
        ? null
        : billAmounts.reduce((a, b) => a > b ? a : b);
    final lowestBill = billAmounts.isEmpty
        ? null
        : billAmounts.reduce((a, b) => a < b ? a : b);

    final active =
        appliances.where((appliance) => appliance.isEnabled).toList();
    final categoryMap = <ApplianceCategory, double>{};
    for (final appliance in active) {
      categoryMap.update(
        appliance.category,
        (value) => value + appliance.monthlyKwh,
        ifAbsent: () => appliance.monthlyKwh,
      );
    }
    final categories = categoryMap.entries
        .map(
          (entry) => ApplianceCategoryReport(
            category: entry.key,
            estimatedKwh: entry.value,
          ),
        )
        .toList()
      ..sort((a, b) => b.estimatedKwh.compareTo(a.estimatedKwh));

    Appliance? highestConsumer;
    Appliance? lowestConsumer;
    if (active.isNotEmpty) {
      final ordered = [...active]
        ..sort((a, b) => b.monthlyKwh.compareTo(a.monthlyKwh));
      highestConsumer = ordered.first;
      lowestConsumer = ordered.last;
    }

    return ReportsAnalytics(
      periodStart: start,
      periodEnd: end,
      summary: ReportSummary(
        totalConsumption: consumptionTotal,
        averageConsumption: averageConsumption,
        highestConsumptionMonth: highestMonth,
        lowestConsumptionMonth: lowestMonth,
        consumptionChangePercent: consumptionChange,
        totalBills: recordedBills.length,
        averageBill: averageBill,
        highestBill: highestBill,
        lowestBill: lowestBill,
        totalRecordedCharges: totalCharges,
        registeredAppliances: appliances.length,
        activeAppliances: active.length,
        highestConsumer: highestConsumer,
        lowestConsumer: lowestConsumer,
      ),
      consumption: consumption,
      bills: billReports,
      categories: categories,
    );
  }

  static List<DateTime> _monthsBetween(DateTime start, DateTime end) {
    final months = <DateTime>[];
    var month = DateTime(start.year, start.month);
    final last = DateTime(end.year, end.month);
    while (!month.isAfter(last)) {
      months.add(month);
      month = DateTime(month.year, month.month + 1);
    }
    return months;
  }
}
