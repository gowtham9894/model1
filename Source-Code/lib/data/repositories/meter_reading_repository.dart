import 'package:sqflite_common/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/powerplan_database.dart';
import '../models/meter_reading.dart';

class MeterReadingRepository {
  MeterReadingRepository(this.database);

  final PowerPlanDatabase database;
  final Uuid _uuid = const Uuid();

  Future<MeterReading> addReading(MeterReading reading) async {
    reading.validate();
    final record = reading.copyWith(
      id: reading.id.isEmpty ? _uuid.v4() : reading.id,
      createdAt: reading.createdAt ?? DateTime.now(),
    );
    final db = await database.database;
    await db.insert('meter_readings', _toMap(record),
        conflictAlgorithm: ConflictAlgorithm.abort);
    return record;
  }

  Future<List<MeterReading>> getAllReadings() async {
    final db = await database.database;
    final rows =
        await db.query('meter_readings', orderBy: 'reading_date DESC');
    return rows.map(_fromMap).toList();
  }

  Future<List<MeterReading>> getReadingsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database.database;
    final rows = await db.query(
      'meter_readings',
      where: 'reading_date >= ? AND reading_date <= ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'reading_date ASC',
    );
    return rows.map(_fromMap).toList();
  }

  Future<MeterReading> updateReading(MeterReading reading) async {
    reading.validate();
    final db = await database.database;
    final count = await db.update(
      'meter_readings',
      _toMap(reading),
      where: 'id = ?',
      whereArgs: [reading.id],
    );
    if (count == 0) throw StateError('Meter reading not found: ${reading.id}');
    return reading;
  }

  Future<void> deleteReading(String id) async {
    final db = await database.database;
    await db.delete('meter_readings', where: 'id = ?', whereArgs: [id]);
  }

  Map<String, Object?> _toMap(MeterReading reading) => {
        'id': reading.id,
        'previous_reading': reading.previousReading,
        'current_reading': reading.currentReading,
        'reading_date': reading.readingDate.toIso8601String(),
        'billing_period_start':
            reading.billingPeriodStart.toIso8601String(),
        'billing_period_end': reading.billingPeriodEnd.toIso8601String(),
        'note': reading.note,
        'is_meter_reset': reading.isMeterReset ? 1 : 0,
        'created_at': reading.createdAt?.toIso8601String(),
      };

  MeterReading _fromMap(Map<String, Object?> map) => MeterReading(
        id: map['id'] as String,
        previousReading: (map['previous_reading'] as num).toDouble(),
        currentReading: (map['current_reading'] as num).toDouble(),
        readingDate: DateTime.parse(map['reading_date'] as String),
        billingPeriodStart:
            DateTime.parse(map['billing_period_start'] as String),
        billingPeriodEnd: DateTime.parse(map['billing_period_end'] as String),
        note: map['note'] as String? ?? '',
        isMeterReset: (map['is_meter_reset'] as int) == 1,
        createdAt: map['created_at'] == null
            ? null
            : DateTime.parse(map['created_at'] as String),
      );
}
