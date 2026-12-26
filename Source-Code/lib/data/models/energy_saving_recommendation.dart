class EnergySavingRecommendation {
  const EnergySavingRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.estimatedUnitsSaved,
    this.estimatedMoneySaved,
    required this.createdAt,
    this.isCompleted = false,
    this.isDismissed = false,
    this.reason = '',
    this.suggestedAction = '',
    this.applianceId,
    this.applianceName,
    this.priority = 'medium',
    this.assumptions = '',
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final double estimatedUnitsSaved;
  final double? estimatedMoneySaved;
  final DateTime createdAt;
  final bool isCompleted;
  final bool isDismissed;
  final String reason;
  final String suggestedAction;
  final String? applianceId;
  final String? applianceName;
  final String priority;
  final String assumptions;

  void validate() {
    if (title.trim().isEmpty || description.trim().isEmpty) {
      throw ArgumentError('Recommendation title and description are required.');
    }
    if (estimatedUnitsSaved < 0 ||
        !estimatedUnitsSaved.isFinite ||
        (estimatedMoneySaved != null &&
            (estimatedMoneySaved! < 0 || !estimatedMoneySaved!.isFinite))) {
      throw ArgumentError('Estimated savings must be non-negative.');
    }
  }

  EnergySavingRecommendation copyWith({
    bool? isCompleted,
    bool? isDismissed,
  }) =>
      EnergySavingRecommendation(
        id: id,
        title: title,
        description: description,
        category: category,
        estimatedUnitsSaved: estimatedUnitsSaved,
        estimatedMoneySaved: estimatedMoneySaved,
        createdAt: createdAt,
        isCompleted: isCompleted ?? this.isCompleted,
        isDismissed: isDismissed ?? this.isDismissed,
        reason: reason,
        suggestedAction: suggestedAction,
        applianceId: applianceId,
        applianceName: applianceName,
        priority: priority,
        assumptions: assumptions,
      );
}
