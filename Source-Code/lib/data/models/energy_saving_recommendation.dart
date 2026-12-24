class EnergySavingRecommendation {
  const EnergySavingRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.estimatedUnitsSaved,
    required this.estimatedMoneySaved,
    required this.createdAt,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final double estimatedUnitsSaved;
  final double estimatedMoneySaved;
  final DateTime createdAt;
  final bool isCompleted;

  void validate() {
    if (title.trim().isEmpty || description.trim().isEmpty) {
      throw ArgumentError('Recommendation title and description are required.');
    }
    if (estimatedUnitsSaved < 0 ||
        estimatedMoneySaved < 0 ||
        !estimatedUnitsSaved.isFinite ||
        !estimatedMoneySaved.isFinite) {
      throw ArgumentError('Estimated savings must be non-negative.');
    }
  }
}
