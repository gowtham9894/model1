
import '../models/billing_settings.dart';
import '../models/tariff_slab.dart';

class SlabBreakdown {
  const SlabBreakdown({
    required this.slabId,
    required this.slabName,
    required this.minKwh,
    this.maxKwh,
    required this.ratePerKwh,
    required this.unitsInSlab,
    required this.charge,
  });

  final String slabId;
  final String slabName;
  final double minKwh;
  final double? maxKwh;
  final double ratePerKwh;
  final double unitsInSlab;
  final double charge;
}

class DetailedBillEstimate {
  const DetailedBillEstimate({
    required this.totalKwh,
    required this.energyCharge,
    required this.fixedCharge,
    required this.additionalCharges,
    required this.taxPercent,
    required this.taxAmount,
    required this.totalBill,
    required this.slabs,
  });

  final double totalKwh;
  final double energyCharge;
  final double fixedCharge;
  final double additionalCharges;
  final double taxPercent;
  final double taxAmount;
  final double totalBill;
  final List<SlabBreakdown> slabs;
}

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

  static double roundMoney(double value) =>
      (value * 100).roundToDouble() / 100;

  DetailedBillEstimate calculateDetailed({
    required double totalKwh,
    required List<TariffSlab> slabs,
    double additionalCharges = 0,
    double taxPercent = 0,
  }) {
    if (!totalKwh.isFinite || totalKwh < 0) {
      throw ArgumentError('Electricity consumption must be non-negative.');
    }
    if (!additionalCharges.isFinite || additionalCharges < 0 ||
        !taxPercent.isFinite || taxPercent < 0) {
      throw ArgumentError('Additional charges and tax must be non-negative.');
    }
    if (slabs.isEmpty) {
      throw StateError('A tariff configuration is required.');
    }

    final ordered = List<TariffSlab>.of(slabs)
      ..sort((a, b) => a.minKwh.compareTo(b.minKwh));
    for (final slab in ordered) {
      slab.validate();
    }

    final method = ordered.first.calculationMethod.toLowerCase();
    final breakdown = <SlabBreakdown>[];
    double energyCharge;
    if (method == 'flat') {
      energyCharge = roundMoney(totalKwh * ordered.first.ratePerKwh);
      breakdown.add(SlabBreakdown(
        slabId: ordered.first.id,
        slabName: ordered.first.label,
        minKwh: ordered.first.minKwh,
        maxKwh: ordered.first.maxKwh,
        ratePerKwh: ordered.first.ratePerKwh,
        unitsInSlab: totalKwh,
        charge: energyCharge,
      ));
    } else if (method == 'progressive') {
      energyCharge = 0;
      for (var i = 0; i < ordered.length; i++) {
        final slab = ordered[i];
        if (i == 0 && slab.minKwh != 0) {
          throw ArgumentError('The first tariff slab must start at zero.');
        }
        if (i > 0) {
          final previous = ordered[i - 1];
          if (previous.maxKwh == null ||
              (previous.maxKwh! - slab.minKwh).abs() > 0.000001) {
            throw ArgumentError('Tariff slabs must be continuous.');
          }
        }
        if (totalKwh <= slab.minKwh) break;
        final upper = slab.maxKwh ?? totalKwh;
        final capped = totalKwh < upper ? totalKwh : upper;
        final units = capped - slab.minKwh;
        if (units <= 0) continue;
        final charge = roundMoney(units * slab.ratePerKwh);
        energyCharge += charge;
        breakdown.add(SlabBreakdown(
          slabId: slab.id,
          slabName: slab.label,
          minKwh: slab.minKwh,
          maxKwh: slab.maxKwh,
          ratePerKwh: slab.ratePerKwh,
          unitsInSlab: roundMoney(units),
          charge: charge,
        ));
      }
    } else {
      throw ArgumentError(
        'Unsupported tariff calculation method: $method',
      );
    }

    energyCharge = roundMoney(energyCharge);
    final fixedCharge = roundMoney(
      ordered.map((s) => s.fixedCharge).fold(0.0, (a, b) => b > a ? b : a),
    );
    final taxableBase = energyCharge + fixedCharge + roundMoney(additionalCharges);
    final taxAmount = roundMoney(taxableBase * taxPercent / 100);
    final totalBill = roundMoney(
      taxableBase + taxAmount,
    );
    return DetailedBillEstimate(
      totalKwh: roundMoney(totalKwh),
      energyCharge: energyCharge,
      fixedCharge: fixedCharge,
      additionalCharges: roundMoney(additionalCharges),
      taxPercent: roundMoney(taxPercent),
      taxAmount: taxAmount,
      totalBill: totalBill,
      slabs: breakdown,
    );
  }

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
