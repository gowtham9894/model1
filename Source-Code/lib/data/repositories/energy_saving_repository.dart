import 'package:sqflite_common/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../database/powerplan_database.dart';
import '../models/energy_saving_recommendation.dart';

class EnergySavingRepository {
  EnergySavingRepository(this.database);

  final PowerPlanDatabase database;
  final Uuid _uuid = const Uuid();

  Future<EnergySavingRecommendation> add(
    EnergySavingRecommendation recommendation,
  ) async {
    recommendation.validate();
    final saved = EnergySavingRecommendation(
      id: recommendation.id.isEmpty ? _uuid.v4() : recommendation.id,
      title: recommendation.title,
      description: recommendation.description,
      category: recommendation.category,
      estimatedUnitsSaved: recommendation.estimatedUnitsSaved,
      estimatedMoneySaved: recommendation.estimatedMoneySaved,
      createdAt: recommendation.createdAt,
      isCompleted: recommendation.isCompleted,
      isDismissed: recommendation.isDismissed,
      reason: recommendation.reason,
      suggestedAction: recommendation.suggestedAction,
      applianceId: recommendation.applianceId,
      applianceName: recommendation.applianceName,
      priority: recommendation.priority,
      assumptions: recommendation.assumptions,
    );
    final db = await database.database;
    await db.insert(
      'energy_saving_recommendations',
      {
        'id': saved.id,
        'title': saved.title,
        'description': saved.description,
        'category': saved.category,
        'estimated_units_saved': saved.estimatedUnitsSaved,
        'estimated_money_saved': saved.estimatedMoneySaved,
        'created_at': saved.createdAt.toIso8601String(),
        'is_completed': saved.isCompleted ? 1 : 0,
        'is_dismissed': saved.isDismissed ? 1 : 0,
        'reason': saved.reason,
        'suggested_action': saved.suggestedAction,
        'appliance_id': saved.applianceId,
        'appliance_name': saved.applianceName,
        'priority': saved.priority,
        'assumptions': saved.assumptions,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    return saved;
  }

  Future<List<EnergySavingRecommendation>> getAll() async {
    final db = await database.database;
    final rows = await db.query(
      'energy_saving_recommendations',
      orderBy: 'created_at DESC',
    );
    return rows
        .map((map) => EnergySavingRecommendation(
              id: map['id'] as String,
              title: map['title'] as String,
              description: map['description'] as String,
              category: map['category'] as String,
              estimatedUnitsSaved:
                  (map['estimated_units_saved'] as num).toDouble(),
              estimatedMoneySaved:
                  (map['estimated_money_saved'] as num?)?.toDouble(),
              createdAt: DateTime.parse(map['created_at'] as String),
              isCompleted: (map['is_completed'] as int) == 1,
              isDismissed: (map['is_dismissed'] as int?) == 1,
              reason: map['reason'] as String? ?? '',
              suggestedAction: map['suggested_action'] as String? ?? '',
              applianceId: map['appliance_id'] as String?,
              applianceName: map['appliance_name'] as String?,
              priority: map['priority'] as String? ?? 'medium',
              assumptions: map['assumptions'] as String? ?? '',
            ))
        .toList();
  }

  Future<EnergySavingRecommendation> updateStatus(
    EnergySavingRecommendation recommendation,
  ) async {
    recommendation.validate();
    final db = await database.database;
    final count = await db.update(
      'energy_saving_recommendations',
      {
        'is_completed': recommendation.isCompleted ? 1 : 0,
        'is_dismissed': recommendation.isDismissed ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [recommendation.id],
    );
    if (count == 0) {
      throw StateError('Recommendation not found: ${recommendation.id}');
    }
    return recommendation;
  }
}
