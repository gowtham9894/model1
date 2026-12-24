import 'package:sqflite_common/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/powerplan_database.dart';
import '../models/appliance.dart';

class ApplianceRepository {
  ApplianceRepository(this.database);

  final PowerPlanDatabase database;
  final Uuid _uuid = const Uuid();

  Future<Appliance> addAppliance(Appliance appliance) async {
    appliance.validate();
    final now = DateTime.now();
    final record = appliance.copyWith(
      id: appliance.id.isEmpty ? _uuid.v4() : appliance.id,
      createdAt: appliance.createdAt ?? now,
      updatedAt: now,
    );
    final db = await database.database;
    await db.insert('appliances', _toMap(record),
        conflictAlgorithm: ConflictAlgorithm.abort);
    return record;
  }

  Future<List<Appliance>> getAllAppliances() async {
    final db = await database.database;
    final rows = await db.query('appliances', orderBy: 'name COLLATE NOCASE');
    return rows.map(_fromMap).toList();
  }

  Future<Appliance?> getApplianceById(String id) async {
    final db = await database.database;
    final rows =
        await db.query('appliances', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : _fromMap(rows.first);
  }

  Future<Appliance> updateAppliance(Appliance appliance) async {
    appliance.validate();
    final record = appliance.copyWith(updatedAt: DateTime.now());
    final db = await database.database;
    final count = await db.update(
      'appliances',
      _toMap(record),
      where: 'id = ?',
      whereArgs: [record.id],
    );
    if (count == 0) throw StateError('Appliance not found: ${record.id}');
    return record;
  }

  Future<void> deleteAppliance(String id) async {
    final db = await database.database;
    await db.delete('appliances', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, Object?> _toMap(Appliance appliance) => {
        'id': appliance.id,
        'name': appliance.name.trim(),
        'category': appliance.category.name,
        'watts': appliance.watts,
        'quantity': appliance.quantity,
        'daily_hours': appliance.dailyHours,
        'days_per_month': appliance.daysPerMonth,
        'is_enabled': appliance.isEnabled ? 1 : 0,
        'created_at': appliance.createdAt?.toIso8601String(),
        'updated_at': appliance.updatedAt?.toIso8601String(),
      };

  Appliance _fromMap(Map<String, Object?> map) => Appliance(
        id: map['id'] as String,
        name: map['name'] as String,
        category: ApplianceCategory.values.firstWhere(
          (category) => category.name == map['category'],
          orElse: () => ApplianceCategory.other,
        ),
        watts: (map['watts'] as num).toDouble(),
        quantity: map['quantity'] as int,
        dailyHours: (map['daily_hours'] as num).toDouble(),
        daysPerMonth: map['days_per_month'] as int,
        isEnabled: (map['is_enabled'] as int) == 1,
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
        updatedAt: map['updated_at'] == null
            ? null
            : DateTime.parse(map['updated_at'] as String),
      );
}
