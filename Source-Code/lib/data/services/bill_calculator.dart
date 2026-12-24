
import '../models/billing_settings.dart';
import '../models/tariff_slab.dart';

/// Result of a progressive tariff slab calculation.
class BillEstimate {
  const BillEstimate({
    required this.totalKwh,
    required this.energyCharge,
    required this.fixedCharge,
    required this.taxAmount,
    required this.totalBill,
    required this.activeSlabLabel,
    this.headroomToNextSlab,
  });

  final double totalKwh;
  final double energyCharge;
  final double fixedCharge;
  final double taxAmount;
  final double totalBill;
  final String activeSlabLabel;
  final double? headroomToNextSlab;
}

/// Calculates monthly electricity bills across ordered tariff slabs.
class BillCalculator {
  const BillCalculator();

  BillEstimate calculate({
    required double totalKwh,
    required List<TariffSlab> slabs,
    required BillingSettings settings,
  }) {
    if (!totalKwh.isFinite || totalKwh < 0) {
      throw ArgumentError('Electricity consumption must be non-negative.');
    }

    if (!settings.fixedCharge.isFinite ||
        settings.fixedCharge < 0 ||
        !settings.taxPercent.isFinite ||
        settings.taxPercent < 0) {
      throw ArgumentError('Billing charges and tax must be non-negative.');
    }

    final orderedSlabs = List<TariffSlab>.of(slabs)
      ..sort((a, b) => a.minKwh.compareTo(b.minKwh));

    // Validate tariff ranges and ensure there are no gaps or overlaps.
    for (var i = 0; i < orderedSlabs.length; i++) {
      final slab = orderedSlabs[i];

      if (!slab.minKwh.isFinite ||
          slab.minKwh < 0 ||
          !slab.ratePerKwh.isFinite ||
          slab.ratePerKwh < 0) {
        throw ArgumentError('Invalid tariff slab values.');
      }

      if (slab.maxKwh != null &&
          (!slab.maxKwh!.isFinite || slab.maxKwh! <= slab.minKwh)) {
        throw ArgumentError('Invalid maximum consumption for tariff slab.');
      }

      if (i == 0 && slab.minKwh != 0) {
        throw ArgumentError('The first tariff slab must start at zero.');
      }

      if (i > 0) {
        final previous = orderedSlabs[i - 1];

        if (previous.maxKwh == null ||
            (previous.maxKwh! - slab.minKwh).abs() > 0.000001) {
          throw ArgumentError('Tariff slabs must be continuous.');
        }
      }

      if (i < orderedSlabs.length - 1 && slab.maxKwh == null) {
        throw ArgumentError('Only the final tariff slab can be unlimited.');
      }
    }

    if (orderedSlabs.isNotEmpty &&
        orderedSlabs.last.maxKwh != null) {
      throw ArgumentError('The final tariff slab must have no upper limit.');
    }

    double energyCharge = 0;

    // Calculate the charge separately for each progressive slab.
    for (final slab in orderedSlabs) {
      if (totalKwh <= slab.minKwh) break;
      final upperLimit = slab.maxKwh ?? totalKwh;
      final cappedKwh = totalKwh < upperLimit ? totalKwh : upperLimit;
      final unitsInSlab = cappedKwh - slab.minKwh;

      energyCharge += unitsInSlab * slab.ratePerKwh;
    }

    final fixedCharge = settings.fixedCharge;

    // Tax is applied to energy charges plus fixed charges.
    final taxAmount =
        (energyCharge + fixedCharge) * settings.taxPercent / 100;

    final totalBill = energyCharge + fixedCharge + taxAmount;

    var activeSlabLabel = 'No Slab';
    double? headroomToNextSlab;

    for (var i = 0; i < orderedSlabs.length; i++) {
      final slab = orderedSlabs[i];
      final maxKwh = slab.maxKwh;

      if (maxKwh == null || totalKwh <= maxKwh) {
        activeSlabLabel = slab.label;

        if (maxKwh != null) {
          headroomToNextSlab =
              (maxKwh - totalKwh).clamp(0, double.infinity).toDouble();
        }

        break;
      }
    }

    return BillEstimate(
      totalKwh: totalKwh,
      energyCharge: energyCharge,
      fixedCharge: fixedCharge,
      taxAmount: taxAmount,
      totalBill: totalBill,
      activeSlabLabel: activeSlabLabel,
      headroomToNextSlab: headroomToNextSlab,
    );
  }
}
