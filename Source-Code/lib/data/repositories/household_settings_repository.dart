import 'dart:convert';

import 'package:sqflite_common/sqflite.dart';

import '../database/powerplan_database.dart';
import '../models/household_settings.dart';

class HouseholdSettingsRepository {
  HouseholdSettingsRepository(this.database);

  final PowerPlanDatabase database;

  Future<void> save(HouseholdSettings settings) async {
    settings.validate();
    final db = await database.database;
    await db.insert(
      'household_settings',
      {
        'id': settings.id,
        'user_profile': settings.userProfile,
        'household_name': settings.householdName,
        'household_size': settings.householdSize,
        'location': settings.location,
        'electricity_provider': settings.electricityProvider,
        'tariff_category': settings.tariffCategory,
        'meter_number': settings.meterNumber,
        'preferences_json': jsonEncode(settings.preferences),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<HouseholdSettings?> get() async {
    final db = await database.database;
    final rows =
        await db.query('household_settings', orderBy: 'id', limit: 1);
    if (rows.isEmpty) return null;
    final row = rows.first;
    final decoded =
        jsonDecode(row['preferences_json'] as String? ?? '{}') as Map;
    return HouseholdSettings(
      id: row['id'] as String,
      userProfile: row['user_profile'] as String?,
      householdName: row['household_name'] as String?,
      householdSize: row['household_size'] as int,
      location: row['location'] as String?,
      electricityProvider: row['electricity_provider'] as String?,
      tariffCategory: row['tariff_category'] as String?,
      meterNumber: row['meter_number'] as String?,
      preferences: decoded.map((key, value) => MapEntry(key as String, value as Object)),
    );
  }
}
