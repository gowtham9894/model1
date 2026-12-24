/// Logged electricity meter reading entry.
class MeterReading {
  const MeterReading({
    required this.id,
    required this.readingKwh,
    required this.recordedAt,
    this.note = '',
    this.isMeterReset = false,
  });

  final String id;
  final double readingKwh;
  final DateTime recordedAt;
  final String note;
  final bool isMeterReset;

  MeterReading copyWith({
    String? id,
    double? readingKwh,
    DateTime? recordedAt,
    String? note,
    bool? isMeterReset,
  }) {
    return MeterReading(
      id: id ?? this.id,
      readingKwh: readingKwh ?? this.readingKwh,
      recordedAt: recordedAt ?? this.recordedAt,
      note: note ?? this.note,
      isMeterReset: isMeterReset ?? this.isMeterReset,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'readingKwh': readingKwh,
        'recordedAt': recordedAt.toIso8601String(),
        'note': note,
        'isMeterReset': isMeterReset,
      };

  factory MeterReading.fromJson(Map<String, dynamic> json) => MeterReading(
        id: json['id'] as String,
        readingKwh: (json['readingKwh'] as num).toDouble(),
        recordedAt: DateTime.parse(json['recordedAt'] as String),
        note: json['note'] as String? ?? '',
        isMeterReset: json['isMeterReset'] as bool? ?? false,
      );
}
