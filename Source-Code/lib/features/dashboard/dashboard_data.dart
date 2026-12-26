import '../../data/models/appliance.dart';
import '../../data/models/billing_settings.dart';
import '../../data/models/bill_record.dart';
import '../../data/models/consumption_history.dart';
import '../../data/models/meter_reading.dart';
import '../../data/models/tariff_slab.dart';
import '../../data/services/forecast_engine.dart';
import '../../data/services/smart_savings_engine.dart';
import '../../data/models/energy_saving_recommendation.dart';
import '../appliances/appliance_metrics.dart';

class MonthlyConsumption {
  const MonthlyConsumption({
    required this.month,
    required this.kwh,
    this.isForecast = false,
  });

  final DateTime month;
  final double kwh;
  final bool isForecast;
}

class DashboardData {
  const DashboardData({
    required this.currentKwh,
    required this.previousKwh,
    required this.applianceEstimateKwh,
    required this.registeredApplianceCount,
    required this.highestAppliance,
    required this.monthlyConsumption,
    required this.actualBill,
    required this.recentReadings,
    required this.forecast,
    required this.recommendations,
    required this.averageRecordedBill,
  });

  final double currentKwh;
  final double previousKwh;
  final double applianceEstimateKwh;
  final int registeredApplianceCount;
  final Appliance? highestAppliance;
  final List<MonthlyConsumption> monthlyConsumption;
  final BillRecord? actualBill;
  final List<MeterReading> recentReadings;
  final ForecastResult forecast;
  final List<EnergySavingRecommendation> recommendations;
  final double? averageRecordedBill;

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
    BillingSettings settings = const BillingSettings(),
  }) {
    final activeAppliances =
        appliances.where((appliance) => appliance.isEnabled).toList();
    final applianceEstimate =
        ApplianceMetrics.totalMonthlyKwh(activeAppliances);
    final highest = ApplianceMetrics.highestConsumer(activeAppliances);
    final forecast = const ForecastEngine().forecast(
      now: now,
      readings: readings,
      consumptionHistory: history,
      bills: bills,
      tariffs: tariffs,
      settings: settings,
    );

    final historical = forecast.historicalConsumption;
    final displayedHistory = historical.length <= 5
        ? historical
        : historical.sublist(historical.length - 5);
    final monthly = <MonthlyConsumption>[
      ...displayedHistory.map(
        (point) => MonthlyConsumption(
          month: point.month,
          kwh: point.value,
        ),
      ),
      for (final point in forecast.forecastConsumption
          .where((point) => point.month == forecast.currentMonth))
        MonthlyConsumption(
          month: point.month,
          kwh: point.value,
          isForecast: true,
        ),
    ];

    final currentMonth = forecast.currentMonth;
    final actualBills = bills
        .where((bill) =>
            bill.billingPeriodEnd.year == currentMonth.year &&
            bill.billingPeriodEnd.month == currentMonth.month &&
            (bill.actualBillAmount != null || bill.source != 'estimate'))
        .toList()
      ..sort((a, b) => b.billingPeriodEnd.compareTo(a.billingPeriodEnd));
    final orderedReadings = [...readings]
      ..sort((a, b) => b.readingDate.compareTo(a.readingDate));

    final recommendations = const SmartSavingsEngine()
        .generate(
          now: now,
          appliances: appliances,
          readings: readings,
          tariffs: tariffs,
          settings: settings,
        )
        .take(3)
        .toList();
    final billAmounts =
        bills.map((bill) => bill.actualBillAmount ?? bill.totalBill).toList();
    final averageRecordedBill = billAmounts.isEmpty
        ? null
        : billAmounts.reduce((a, b) => a + b) / billAmounts.length;

    return DashboardData(
      currentKwh: forecast.currentMonthObservedKwh ?? 0,
      previousKwh: forecast.previousMonthKwh ?? 0,
      applianceEstimateKwh: applianceEstimate,
      registeredApplianceCount: appliances.length,
      highestAppliance: highest,
      monthlyConsumption: monthly,
      actualBill: actualBills.isEmpty ? null : actualBills.first,
      recentReadings: orderedReadings.take(6).toList(),
      forecast: forecast,
      recommendations: recommendations,
      averageRecordedBill: averageRecordedBill,
    );
  }
}
