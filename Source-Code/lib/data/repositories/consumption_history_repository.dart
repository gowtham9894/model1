import 'package:sqflite_common/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/powerplan_database.dart';
import '../models/consumption_history.dart';

class ConsumptionHistoryRepository {
  ConsumptionHistoryRepository(this.database);

  final PowerPlanDatabase database;
  final Uuid _uuid = const Uuid();

  Future<ConsumptionHistory> add(ConsumptionHistory record) async {
    record.validate();
    final saved = ConsumptionHistory(
      id: record.id.isEmpty ? _uuid.v4() : record.id,
      date: record.date,
      dailyConsumption: record.dailyConsumption,
      monthlyConsumption: record.monthlyConsumption,
      source: record.source,
      applianceId: record.applianceId,
      meterReadingId: record.meterReadingId,
    );
    final db = await database.database;
    await db.insert(
      'consumption_history',
      {
        'id': saved.id,
        'date': saved.date.toIso8601String(),
        'daily_consumption': saved.dailyConsumption,
        'monthly_consumption': saved.monthlyConsumption,
        'source': saved.source,
        'appliance_id': saved.applianceId,
        'meter_reading_id': saved.meterReadingId,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return saved;
  }

  Future<List<ConsumptionHistory>> getAll() async {
    final db = await database.database;
    final rows =
        await db.query('consumption_history', orderBy: 'date DESC');
    return rows.map(_fromMap).toList();
  }

  ConsumptionHistory _fromMap(Map<String, Object?> map) =>
      ConsumptionHistory(
        id: map['id'] as String,
        date: DateTime.parse(map['date'] as String),
        dailyConsumption: (map['daily_consumption'] as num).toDouble(),
        monthlyConsumption:
            (map['monthly_consumption'] as num?)?.toDouble() ?? 0,
        source: map['source'] as String,
        applianceId: map['appliance_id'] as String?,
        meterReadingId: map['meter_reading_id'] as String?,
      );
}
