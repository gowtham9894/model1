import '../../data/models/meter_reading.dart';

abstract final class MeterReadingMetrics {
  static double calculateUnits({
    required double previousReading,
    required double currentReading,
    required bool isMeterReset,
  }) {
    if (previousReading < 0 || currentReading < 0) return 0;
    if (isMeterReset) return currentReading;
    final units = currentReading - previousReading;
    return units < 0 ? 0 : units;
  }

  static double latestMonthlyUnits(List<MeterReading> readings) {
    if (readings.isEmpty) return 0;
    final latest = [...readings]
      ..sort((a, b) => b.readingDate.compareTo(a.readingDate));
    final now = DateTime.now();
    final matches = latest.where((reading) =>
        reading.readingDate.year == now.year &&
        reading.readingDate.month == now.month);
    if (matches.isEmpty) return latest.first.unitsConsumed;
    return matches.fold<double>(
      0,
      (total, reading) => total + reading.unitsConsumed,
    );
  }

  static List<MeterReading> filterByDate(
    List<MeterReading> readings,
    DateTime? start,
    DateTime? end,
  ) {
    return readings.where((reading) {
      if (start != null &&
          reading.readingDate
              .isBefore(DateTime(start.year, start.month, start.day))) {
        return false;
      }
      if (end != null &&
          reading.readingDate
              .isAfter(DateTime(end.year, end.month, end.day, 23, 59))) {
        return false;
      }
      return true;
    }).toList();
  }
}
