import 'package:sqflite_common/sqflite.dart';

import '../database/powerplan_database.dart';
import '../models/tariff_slab.dart';

class TariffRepository {
  TariffRepository(this.database);

  final PowerPlanDatabase database;

  Future<void> saveTariff(TariffSlab tariff) async {
    tariff.validate();
    await _validateBoundaries([tariff]);
    final db = await database.database;
    await db.insert(
      'tariffs',
      _toMap(tariff),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<TariffSlab>> getTariffs() async {
    final db = await database.database;
    final rows = await db.query(
      'tariffs',
      where: 'is_active = 1',
      orderBy: 'effective_date DESC, min_kwh ASC',
    );
    return rows.map(_fromMap).toList();
  }

  Future<TariffSlab?> getActiveTariff([DateTime? date]) async {
    final at = date ?? DateTime.now();
    final expiryCheck = DateTime(at.year, at.month, at.day);
    final db = await database.database;
    final rows = await db.query(
      'tariffs',
      where: 'is_active = 1 '
          'AND (effective_date IS NULL OR effective_date <= ?) '
          'AND (expiry_date IS NULL OR expiry_date >= ?)',
      whereArgs: [at.toIso8601String(), expiryCheck.toIso8601String()],
      orderBy: 'effective_date DESC, min_kwh ASC',
      limit: 1,
    );
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  Future<void> updateTariff(TariffSlab tariff) async {
    tariff.validate();
    final db = await database.database;
    final count = await db.update(
      'tariffs',
      _toMap(tariff),
      where: 'id = ?',
      whereArgs: [tariff.id],
    );
    if (count == 0) throw StateError('Tariff not found: ${tariff.id}');
  }

  Future<void> deleteTariff(String id) async {
    final db = await database.database;
    await db.update(
      'tariffs',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> _validateBoundaries(List<TariffSlab> tariffs) async {
    final existing = await getTariffs();
    final merged = <TariffSlab>[
      ...existing.where((item) => !tariffs.any((t) => t.id == item.id)),
      ...tariffs,
    ]..sort((a, b) => a.minKwh.compareTo(b.minKwh));

    for (var i = 0; i < merged.length; i++) {
      final slab = merged[i];
      slab.validate();
      if (i == 0 && slab.minKwh != 0) {
        throw ArgumentError('The first tariff slab must start at zero.');
      }
      if (i > 0) {
        final previous = merged[i - 1];
        if (previous.maxKwh == null ||
            (previous.maxKwh! - slab.minKwh).abs() > 0.000001) {
          throw ArgumentError('Tariff slabs must be continuous.');
        }
      }
      if (i < merged.length - 1 && slab.maxKwh == null) {
        throw ArgumentError('Only the final tariff slab can be unlimited.');
      }
    }
  }

  Map<String, Object?> _toMap(TariffSlab tariff) => {
        'id': tariff.id,
        'label': tariff.label,
        'min_kwh': tariff.minKwh,
        'max_kwh': tariff.maxKwh,
        'rate_per_kwh': tariff.ratePerKwh,
        'fixed_charge': tariff.fixedCharge,
        'provider': tariff.provider,
        'region': tariff.region,
        'effective_date': tariff.effectiveDate?.toIso8601String(),
        'expiry_date': tariff.expiryDate?.toIso8601String(),
        'calculation_method': tariff.calculationMethod,
        'is_active': 1,
      };

  TariffSlab _fromMap(Map<String, Object?> map) => TariffSlab(
        id: map['id'] as String,
        label: map['label'] as String,
        minKwh: (map['min_kwh'] as num).toDouble(),
        maxKwh: (map['max_kwh'] as num?)?.toDouble(),
        ratePerKwh: (map['rate_per_kwh'] as num).toDouble(),
        fixedCharge: (map['fixed_charge'] as num?)?.toDouble() ?? 0,
        provider: map['provider'] as String?,
        region: map['region'] as String?,
        effectiveDate: map['effective_date'] == null
            ? null
            : DateTime.parse(map['effective_date'] as String),
        expiryDate: map['expiry_date'] == null
            ? null
            : DateTime.parse(map['expiry_date'] as String),
        calculationMethod:
            map['calculation_method'] as String? ?? 'progressive',
      );
}
