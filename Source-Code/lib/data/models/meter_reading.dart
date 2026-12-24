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
}
