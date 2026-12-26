import '../models/appliance.dart';
import '../models/billing_settings.dart';
import '../models/energy_saving_recommendation.dart';
import '../models/meter_reading.dart';
import '../models/tariff_slab.dart';
import 'bill_calculator.dart';

/// Generates explainable, duplicate-free household energy recommendations.
class SmartSavingsEngine {
  const SmartSavingsEngine({BillCalculator calculator = const BillCalculator()})
      : _calculator = calculator;

  final BillCalculator _calculator;

  List<EnergySavingRecommendation> generate({
    required DateTime now,
    required List<Appliance> appliances,
    required List<MeterReading> readings,
    required List<TariffSlab> tariffs,
    BillingSettings settings = const BillingSettings(),
  }) {
    final recommendations = <EnergySavingRecommendation>[];
    final active =
        appliances.where((appliance) => appliance.isEnabled).toList();
    final ordered = [...active]
      ..sort((a, b) => b.monthlyKwh.compareTo(a.monthlyKwh));

    final totalApplianceKwh = ordered.fold<double>(
      0,
      (total, appliance) => total + appliance.monthlyKwh,
    );

    for (final appliance in ordered) {
      final reductionHours = _recommendedReductionHours(appliance);
      if (reductionHours <= 0 || appliance.dailyHours <= 0) continue;
      final reducedHours = appliance.dailyHours - reductionHours;
      if (reducedHours < 0) continue;

      final energySaved = appliance.watts *
          appliance.quantity *
          reductionHours *
          appliance.daysPerMonth /
          1000;
      if (energySaved <= 0) continue;

      final moneySaved = _moneySaved(
        householdBeforeKwh: totalApplianceKwh,
        householdAfterKwh: totalApplianceKwh - energySaved,
        tariffs: tariffs,
        settings: settings,
      );

      final category = _categoryFor(appliance.category);
      final isHighImpact = appliance.monthlyKwh >= totalApplianceKwh * 0.25 ||
          appliance.category == ApplianceCategory.airConditioner ||
          appliance.category == ApplianceCategory.waterHeater;
      final priority = isHighImpact ? 'high' : 'medium';
      final action = _actionFor(appliance);
      final title = _titleFor(appliance, reductionHours);

      recommendations.add(
        EnergySavingRecommendation(
          id: 'appliance-${appliance.id}-reduce-usage',
          title: title,
          description:
              '${appliance.name} is estimated to use ${appliance.monthlyKwh.toStringAsFixed(1)} kWh per month.',
          category: category,
          estimatedUnitsSaved: energySaved,
          estimatedMoneySaved: moneySaved,
          createdAt: now,
          reason:
              '${appliance.name} contributes ${appliance.monthlyKwh.toStringAsFixed(1)} kWh '
              'of the estimated ${totalApplianceKwh.toStringAsFixed(1)} kWh household usage.',
          suggestedAction: action,
          applianceId: appliance.id,
          applianceName: appliance.name,
          priority: priority,
          assumptions:
              'Assumes ${appliance.watts.toStringAsFixed(0)} W, quantity ${appliance.quantity}, '
              '${appliance.daysPerMonth} usage days, and reducing use by '
              '${reductionHours.toStringAsFixed(1)} hour(s) per day. '
              'Savings are estimates, not guaranteed reductions.',
        ),
      );
    }

    if (readings.isNotEmpty && active.isNotEmpty) {
      final orderedReadings = [...readings]
        ..sort((a, b) => b.readingDate.compareTo(a.readingDate));
      final latest = orderedReadings.first;
      final actual = latest.unitsConsumed;
      if (actual.isFinite && actual > 0) {
        final variance = totalApplianceKwh == 0
            ? 0
            : (actual - totalApplianceKwh) / totalApplianceKwh;
        if (variance.abs() >= 0.25) {
          recommendations.add(
            EnergySavingRecommendation(
              id: 'consumption-review-${latest.id}',
              title: variance > 0
                  ? 'Review unusually high meter consumption'
                  : 'Check appliance meter estimates',
              description: variance > 0
                  ? 'Recorded consumption is more than 25% above the appliance estimate.'
                  : 'Recorded consumption is more than 25% below the appliance estimate.',
              category: 'General household energy use',
              estimatedUnitsSaved: variance > 0
                  ? (actual - totalApplianceKwh)
                      .clamp(0, double.infinity)
                      .toDouble()
                  : 0,
              estimatedMoneySaved: null,
              createdAt: now,
              reason:
                  'The latest meter period recorded ${actual.toStringAsFixed(1)} kWh, '
                  'while active appliances estimate ${totalApplianceKwh.toStringAsFixed(1)} kWh.',
              suggestedAction:
                  'Review high-use appliances, compare meter readings, and check for changed usage patterns.',
              priority: 'high',
              assumptions:
                  'Compares the latest meter-period consumption with the estimate from active appliances. '
                  'The difference is for investigation and does not itself guarantee a reduction.',
            ),
          );
        }
      }
    }

    if (active.isEmpty) {
      recommendations.add(
        EnergySavingRecommendation(
          id: 'general-enable-appliance-monitoring',
          title: 'Start tracking high-use appliances',
          description:
              'Add and enable appliances to receive appliance-specific energy-saving recommendations.',
          category: 'General household energy use',
          estimatedUnitsSaved: 0,
          createdAt: now,
          reason:
              'No active appliance information is available for a personalized estimate.',
          suggestedAction:
              'Add your main appliances and enter realistic wattage and usage details.',
          priority: 'low',
          assumptions:
              'This is a general setup recommendation; no kWh or monetary savings are claimed.',
        ),
      );
    }

    final unique = <String, EnergySavingRecommendation>{};
    for (final recommendation in recommendations) {
      unique.putIfAbsent(recommendation.id, () => recommendation);
    }
    final sorted = unique.values.toList()
      ..sort((a, b) {
        final rank = {'high': 0, 'medium': 1, 'low': 2};
        final priorityCompare = rank[a.priority]!.compareTo(rank[b.priority]!);
        if (priorityCompare != 0) return priorityCompare;
        return b.estimatedUnitsSaved.compareTo(a.estimatedUnitsSaved);
      });
    return sorted;
  }

  double? _moneySaved({
    required double householdBeforeKwh,
    required double householdAfterKwh,
    required List<TariffSlab> tariffs,
    required BillingSettings settings,
  }) {
    if (tariffs.isEmpty) return null;
    try {
      final before = _calculator.calculateDetailed(
        totalKwh: householdBeforeKwh,
        slabs: tariffs,
        taxPercent: settings.taxPercent,
      );
      final after = _calculator.calculateDetailed(
        totalKwh: householdAfterKwh,
        slabs: tariffs,
        taxPercent: settings.taxPercent,
      );
      final difference = before.totalBill - after.totalBill;
      return difference > 0 ? (difference * 100).roundToDouble() / 100 : 0;
    } on ArgumentError {
      return null;
    } on StateError {
      return null;
    }
  }

  static double _recommendedReductionHours(Appliance appliance) {
    switch (appliance.category) {
      case ApplianceCategory.airConditioner:
        return appliance.dailyHours >= 2 ? 1 : 0.5;
      case ApplianceCategory.waterHeater:
        return appliance.dailyHours >= 1 ? 0.5 : 0.25;
      case ApplianceCategory.lighting:
        return appliance.dailyHours >= 2 ? 1 : 0.5;
      case ApplianceCategory.washingMachine:
        return appliance.quantity >= 1 && appliance.dailyHours >= 1 ? 0.5 : 0;
      case ApplianceCategory.ceilingFan:
      case ApplianceCategory.television:
      case ApplianceCategory.computer:
        return appliance.dailyHours >= 4 ? 1 : 0.5;
      case ApplianceCategory.refrigerator:
      case ApplianceCategory.waterPump:
      case ApplianceCategory.other:
        return appliance.dailyHours >= 2 ? 0.5 : 0;
    }
  }

  static String _categoryFor(ApplianceCategory category) {
    switch (category) {
      case ApplianceCategory.airConditioner:
        return 'Air conditioning';
      case ApplianceCategory.lighting:
        return 'Lighting';
      case ApplianceCategory.washingMachine:
      case ApplianceCategory.refrigerator:
        return 'Kitchen appliances';
      case ApplianceCategory.waterHeater:
        return 'Water heating';
      case ApplianceCategory.television:
      case ApplianceCategory.computer:
        return 'Standby power';
      case ApplianceCategory.ceilingFan:
      case ApplianceCategory.waterPump:
      case ApplianceCategory.other:
        return 'Appliance usage';
    }
  }

  static String _titleFor(Appliance appliance, double reductionHours) {
    switch (appliance.category) {
      case ApplianceCategory.airConditioner:
        return 'Reduce ${appliance.name} usage';
      case ApplianceCategory.lighting:
        return 'Use lighting efficiently';
      case ApplianceCategory.washingMachine:
        return 'Run ${appliance.name} more efficiently';
      case ApplianceCategory.waterHeater:
        return 'Shorten water-heater operating time';
      case ApplianceCategory.television:
      case ApplianceCategory.computer:
        return 'Cut standby and idle use';
      case ApplianceCategory.refrigerator:
      case ApplianceCategory.ceilingFan:
      case ApplianceCategory.waterPump:
      case ApplianceCategory.other:
        return 'Reduce ${appliance.name} usage';
    }
  }

  static String _actionFor(Appliance appliance) {
    switch (appliance.category) {
      case ApplianceCategory.airConditioner:
        return 'Increase the thermostat setting slightly and turn the AC off when the room is unoccupied.';
      case ApplianceCategory.lighting:
        return 'Replace inefficient bulbs with LEDs where practical and switch off unused lights.';
      case ApplianceCategory.washingMachine:
        return 'Use full loads and select the shortest suitable wash cycle.';
      case ApplianceCategory.waterHeater:
        return 'Schedule hot-water use and reduce unnecessary heating time.';
      case ApplianceCategory.television:
      case ApplianceCategory.computer:
        return 'Enable power-saving modes and switch off equipment when not in use.';
      case ApplianceCategory.refrigerator:
        return 'Keep doors closed, set a suitable temperature, and clean condenser coils.';
      case ApplianceCategory.ceilingFan:
        return 'Use only occupied rooms and switch fans off before leaving.';
      case ApplianceCategory.waterPump:
        return 'Avoid duplicate pumping cycles and use a suitable operating schedule.';
      case ApplianceCategory.other:
        return 'Switch off this appliance when it is not needed and review its operating hours.';
    }
  }
}
