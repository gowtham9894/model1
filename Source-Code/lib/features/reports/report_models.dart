import '../../data/models/appliance.dart';

enum ReportPeriod { last6Months, last12Months, currentYear, custom }

class MonthlyConsumptionReport {
  const MonthlyConsumptionReport({
    required this.month,
    required this.actualKwh,
    required this.forecastKwh,
  });

  final DateTime month;
  final double? actualKwh;
  final double? forecastKwh;
}

class MonthlyBillReport {
  const MonthlyBillReport({
    required this.month,
    required this.actualAmount,
    required this.estimatedAmount,
  });

  final DateTime month;
  final double? actualAmount;
  final double? estimatedAmount;
}

class ApplianceCategoryReport {
  const ApplianceCategoryReport({
    required this.category,
    required this.estimatedKwh,
  });

  final ApplianceCategory category;
  final double estimatedKwh;
}

class ReportSummary {
  const ReportSummary({
    required this.totalConsumption,
    required this.averageConsumption,
    required this.highestConsumptionMonth,
    required this.lowestConsumptionMonth,
    required this.consumptionChangePercent,
    required this.totalBills,
    required this.averageBill,
    required this.highestBill,
    required this.lowestBill,
    required this.totalRecordedCharges,
    required this.registeredAppliances,
    required this.activeAppliances,
    required this.highestConsumer,
    required this.lowestConsumer,
  });

  final double totalConsumption;
  final double? averageConsumption;
  final DateTime? highestConsumptionMonth;
  final DateTime? lowestConsumptionMonth;
  final double? consumptionChangePercent;
  final int totalBills;
  final double? averageBill;
  final double? highestBill;
  final double? lowestBill;
  final double totalRecordedCharges;
  final int registeredAppliances;
  final int activeAppliances;
  final Appliance? highestConsumer;
  final Appliance? lowestConsumer;
}

class ReportsAnalytics {
  const ReportsAnalytics({
    required this.periodStart,
    required this.periodEnd,
    required this.summary,
    required this.consumption,
    required this.bills,
    required this.categories,
  });

  final DateTime periodStart;
  final DateTime periodEnd;
  final ReportSummary summary;
  final List<MonthlyConsumptionReport> consumption;
  final List<MonthlyBillReport> bills;
  final List<ApplianceCategoryReport> categories;
}
