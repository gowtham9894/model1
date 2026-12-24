/// Progressive electricity tariff slab tier.
class TariffSlab {
  const TariffSlab({
    required this.id,
    required this.label,
    required this.minKwh,
    this.maxKwh,
    required this.ratePerKwh,
  });

  final String id;
  final String label;
  final double minKwh;
  final double? maxKwh;
  final double ratePerKwh;
}
