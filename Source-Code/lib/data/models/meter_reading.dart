/// Electricity meter reading with period and optional rollover support.
class MeterReading {
  const MeterReading({
    required this.id,
    required this.previousReading,
    required this.currentReading,
    required this.readingDate,
    required this.billingPeriodStart,
    required this.billingPeriodEnd,
    this.note = '',
    this.isMeterReset = false,
    this.createdAt,
  });

  final String id;
  final double previousReading;
  final double currentReading;
  final DateTime readingDate;
  final DateTime billingPeriodStart;
  final DateTime billingPeriodEnd;
  final String note;
  final bool isMeterReset;
  final DateTime? createdAt;

  double get unitsConsumed =>
      isMeterReset ? currentReading : currentReading - previousReading;

  void validate() {
    if (!previousReading.isFinite ||
        !currentReading.isFinite ||
        previousReading < 0 ||
        currentReading < 0) {
      throw ArgumentError('Meter readings must be finite non-negative numbers.');
    }
    final today = DateTime.now();
    final readingDay =
        DateTime(readingDate.year, readingDate.month, readingDate.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    if (readingDay.isAfter(todayDay)) {
      throw ArgumentError('Reading date cannot be in the future.');
    }
    if (!isMeterReset && currentReading < previousReading) {
      throw ArgumentError(
        'Current reading cannot be lower unless a meter rollover is recorded.',
      );
    }
    if (billingPeriodEnd.isBefore(billingPeriodStart)) {
      throw ArgumentError('Billing period end cannot precede its start.');
    }
  }

  MeterReading copyWith({
    String? id,
    double? previousReading,
    double? currentReading,
    DateTime? readingDate,
    DateTime? billingPeriodStart,
    DateTime? billingPeriodEnd,
    String? note,
    bool? isMeterReset,
    DateTime? createdAt,
  }) {
    return MeterReading(
      id: id ?? this.id,
      previousReading: previousReading ?? this.previousReading,
      currentReading: currentReading ?? this.currentReading,
      readingDate: readingDate ?? this.readingDate,
      billingPeriodStart: billingPeriodStart ?? this.billingPeriodStart,
      billingPeriodEnd: billingPeriodEnd ?? this.billingPeriodEnd,
      note: note ?? this.note,
      isMeterReset: isMeterReset ?? this.isMeterReset,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'previousReading': previousReading,
        'currentReading': currentReading,
        'readingDate': readingDate.toIso8601String(),
        'billingPeriodStart': billingPeriodStart.toIso8601String(),
        'billingPeriodEnd': billingPeriodEnd.toIso8601String(),
        'note': note,
        'isMeterReset': isMeterReset,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory MeterReading.fromJson(Map<String, dynamic> json) {
    final readingDate =
        DateTime.parse(json['readingDate'] as String? ?? json['recordedAt'] as String);
    final previous = (json['previousReading'] as num?)?.toDouble() ?? 0;
    final current = (json['currentReading'] as num?)?.toDouble() ??
        (json['readingKwh'] as num?)?.toDouble() ??
        0;
    return MeterReading(
      id: json['id'] as String,
      previousReading: previous,
      currentReading: current,
      readingDate: readingDate,
      billingPeriodStart: json['billingPeriodStart'] == null
          ? readingDate
          : DateTime.parse(json['billingPeriodStart'] as String),
      billingPeriodEnd: json['billingPeriodEnd'] == null
          ? readingDate
          : DateTime.parse(json['billingPeriodEnd'] as String),
      note: json['note'] as String? ?? '',
      isMeterReset: json['isMeterReset'] as bool? ?? false,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );
  }
}
