import '../models/tariff_slab.dart';

/// Default household seed data for first-run offline experience.
abstract final class SeedData {
  static List<TariffSlab> defaultSlabs() => const [
        TariffSlab(id: 's1', label: 'Slab 1 (0–100)', minKwh: 0, maxKwh: 100, ratePerKwh: 3.5),
        TariffSlab(id: 's2', label: 'Slab 2 (101–200)', minKwh: 100, maxKwh: 200, ratePerKwh: 5.0),
        TariffSlab(id: 's3', label: 'Slab 3 (201–400)', minKwh: 200, maxKwh: 400, ratePerKwh: 7.0),
        TariffSlab(id: 's4', label: 'Slab 4 (401+)', minKwh: 400, ratePerKwh: 9.0),
      ];
}
