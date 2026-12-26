import '../models/bill_record.dart';
import '../models/billing_settings.dart';
import '../models/consumption_history.dart';
import '../models/meter_reading.dart';
import '../models/tariff_slab.dart';
import 'bill_calculator.dart';

enum ConsumptionTrend { increasing, decreasing, stable, unavailable }

enum ForecastConfidence { insufficient, low, moderate, high }

class ForecastChartPoint {
  const ForecastChartPoint({
    required this.month,
    required this.value,
    required this.isForecast,
    required this.source,
  });

  final DateTime month;
  final double value;
  final bool isForecast;
  final String source;
}

class ForecastResult {
  const ForecastResult({
    required this.currentMonth,
    required this.currentMonthObservedKwh,
    required this.currentMonthForecastKwh,
    required this.currentMonthBill,
    required this.currentMonthObservedThrough,
    required this.previousMonthKwh,
    required this.previousMonthBill,
    required this.previousMonthBillSource,
    required this.averageMonthlyKwh,
    required this.completedHistoryMonths,
    required this.currentMonthObservedDays,
    required this.confidence,
    required this.trend,
    required this.nextMonthKwh,
    required this.nextMonthBill,
    required this.nextThreeMonthsKwh,
    required this.nextThreeMonthsBill,
    required this.tariffWarning,
    required this.explanation,
    required this.historicalConsumption,
    required this.historicalBills,
    required this.forecastConsumption,
    required this.forecastBills,
  });

  final DateTime currentMonth;
  final double? currentMonthObservedKwh;
  final double? currentMonthForecastKwh;
  final double? currentMonthBill;
  final DateTime? currentMonthObservedThrough;
  final double? previousMonthKwh;
  final double? previousMonthBill;
  final String? previousMonthBillSource;
  final double? averageMonthlyKwh;
  final int completedHistoryMonths;
  final int currentMonthObservedDays;
  final ForecastConfidence confidence;
  final ConsumptionTrend trend;
  final double? nextMonthKwh;
  final double? nextMonthBill;
  final double? nextThreeMonthsKwh;
  final double? nextThreeMonthsBill;
  final String? tariffWarning;
  final List<String> explanation;
  final List<ForecastChartPoint> historicalConsumption;
  final List<ForecastChartPoint> historicalBills;
  final List<ForecastChartPoint> forecastConsumption;
  final List<ForecastChartPoint> forecastBills;

  bool get canForecastNextMonth => nextMonthKwh != null;
  bool get canForecastNextThreeMonths => nextThreeMonthsKwh != null;
}

/// Transparent monthly forecasts based on observed meter and billing data.
class ForecastEngine {
  const ForecastEngine({BillCalculator calculator = const BillCalculator()})
      : _calculator = calculator;

  final BillCalculator _calculator;

  ForecastResult forecast({
    required DateTime now,
    required List<MeterReading> readings,
    required List<ConsumptionHistory> consumptionHistory,
    required List<BillRecord> bills,
    required List<TariffSlab> tariffs,
    BillingSettings settings = const BillingSettings(),
    double additionalCharges = 0,
  }) {
    if (!additionalCharges.isFinite || additionalCharges < 0) {
      throw ArgumentError('Additional charges must be non-negative.');
    }

    final today = _date(now);
    final currentMonth = DateTime(today.year, today.month);
    final usageByMonth = <DateTime, _MonthUsage>{};

    for (final reading in readings) {
      final start = _date(reading.billingPeriodStart);
      final readingDate = _date(reading.readingDate);
      if (readingDate.isAfter(today)) continue;
      final end = _date(reading.billingPeriodEnd).isBefore(readingDate)
          ? _date(reading.billingPeriodEnd)
          : readingDate;
      if (end.isBefore(start)) {
        throw ArgumentError('Meter reading has an invalid billing period.');
      }
      _validateUnits(reading.unitsConsumed, 'Meter reading');
      _allocate(
        usageByMonth,
        start,
        end,
        reading.unitsConsumed,
      );
    }

    _addMeterHistory(usageByMonth, consumptionHistory, today);

    for (final bill in bills) {
      final start = _date(bill.billingPeriodStart);
      final end = _date(bill.billingPeriodEnd);
      if (!DateTime(end.year, end.month).isBefore(currentMonth)) continue;
      if (end.isBefore(start)) {
        throw ArgumentError('Saved bill has an invalid billing period.');
      }
      _validateUnits(bill.unitsConsumed, 'Saved bill');
      _allocate(
        usageByMonth,
        start,
        end,
        bill.unitsConsumed,
        onlyWhenMissing: true,
      );
    }

    final currentUsage = usageByMonth[currentMonth];
    final currentObservedKwh =
        currentUsage?.hasData == true ? currentUsage!.kwh : null;
    final currentObservedDays = currentUsage?.coveredDays ?? 0;
    final currentObservedThrough = currentUsage?.latestObservedDate;
    final daysInCurrentMonth = _daysInMonth(currentMonth);
    final currentForecastKwh =
        currentObservedKwh == null || currentObservedDays == 0
            ? null
            : currentObservedKwh / currentObservedDays * daysInCurrentMonth;

    final completeMonths = usageByMonth.entries
        .where((entry) =>
            entry.key.isBefore(currentMonth) &&
            entry.value.coveredDays >= _daysInMonth(entry.key))
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final recentComplete = completeMonths.length <= 3
        ? completeMonths
        : completeMonths.sublist(completeMonths.length - 3);
    final averageMonthlyKwh = recentComplete.isEmpty
        ? null
        : recentComplete
                .map((entry) => entry.value.kwh)
                .reduce((a, b) => a + b) /
            recentComplete.length;
    final canForecastNext = completeMonths.length >= 2;
    final nextMonthKwh = canForecastNext ? averageMonthlyKwh : null;
    final nextThreeMonthsKwh = canForecastNext ? averageMonthlyKwh! * 3 : null;

    final tariff = _selectTariff(tariffs, now);
    String? tariffWarning = tariff.warning;
    double? billFor(double? kwh) {
      if (kwh == null || tariff.slabs == null) return null;
      try {
        final tariffFixedCharge = tariff.slabs!
            .map((slab) => slab.fixedCharge)
            .fold<double>(
                0, (largest, value) => value > largest ? value : largest);
        final fixedCharge = settings.fixedCharge > tariffFixedCharge
            ? settings.fixedCharge
            : tariffFixedCharge;
        final billSlabs = tariff.slabs!
            .map((slab) => slab.copyWith(fixedCharge: fixedCharge))
            .toList();
        return _calculator
            .calculateDetailed(
              totalKwh: kwh,
              slabs: billSlabs,
              additionalCharges: additionalCharges,
              taxPercent: settings.taxPercent,
            )
            .totalBill;
      } on ArgumentError catch (error) {
        tariffWarning = 'Tariff configuration is invalid: $error';
      } on StateError catch (error) {
        tariffWarning = 'Tariff configuration is unavailable: $error';
      }
      return null;
    }

    final currentBill = billFor(currentForecastKwh);
    final nextMonthBill = billFor(nextMonthKwh);
    final nextThreeMonthsBill =
        nextMonthBill == null ? null : nextMonthBill * 3;

    final previousMonth = DateTime(currentMonth.year, currentMonth.month - 1);
    final previousUsage = usageByMonth[previousMonth];
    final previousBillRecords = bills
        .where((bill) =>
            bill.billingPeriodEnd.year == previousMonth.year &&
            bill.billingPeriodEnd.month == previousMonth.month)
        .toList()
      ..sort((a, b) => b.billingPeriodEnd.compareTo(a.billingPeriodEnd));
    final previousBillRecord =
        previousBillRecords.isEmpty ? null : previousBillRecords.first;
    final previousBillAmount = previousBillRecord == null
        ? null
        : previousBillRecord.actualBillAmount ?? previousBillRecord.totalBill;

    final trend = completeMonths.length < 2
        ? ConsumptionTrend.unavailable
        : _trend(
            completeMonths[completeMonths.length - 2].value.kwh,
            completeMonths.last.value.kwh,
          );
    final confidence = _confidence(
      completeMonths.length,
      currentObservedKwh != null,
    );

    final historyConsumptionPoints = completeMonths
        .map((entry) => ForecastChartPoint(
              month: entry.key,
              value: entry.value.kwh,
              isForecast: false,
              source: entry.value.source,
            ))
        .toList();
    final historyBillPoints = _billPoints(bills, currentMonth);
    final forecastConsumptionPoints = <ForecastChartPoint>[];
    final forecastBillPoints = <ForecastChartPoint>[];
    void addForecastPoint(DateTime month, double? kwh, double? bill) {
      if (kwh == null) return;
      forecastConsumptionPoints.add(ForecastChartPoint(
        month: month,
        value: kwh,
        isForecast: true,
        source: 'Forecast',
      ));
      if (bill != null) {
        forecastBillPoints.add(ForecastChartPoint(
          month: month,
          value: bill,
          isForecast: true,
          source: 'Forecast',
        ));
      }
    }

    addForecastPoint(currentMonth, currentForecastKwh, currentBill);
    if (canForecastNext) {
      final nextMonth = DateTime(currentMonth.year, currentMonth.month + 1);
      addForecastPoint(nextMonth, nextMonthKwh, nextMonthBill);
      for (var offset = 2; offset <= 3; offset++) {
        final month = DateTime(currentMonth.year, currentMonth.month + offset);
        addForecastPoint(
          month,
          averageMonthlyKwh,
          billFor(averageMonthlyKwh),
        );
      }
    }

    final explanations = <String>[];
    if (averageMonthlyKwh != null) {
      explanations.add(
        'Your average across the ${recentComplete.length} most recent completed '
        'billing months is ${averageMonthlyKwh.toStringAsFixed(1)} kWh.',
      );
    }
    if (currentForecastKwh != null) {
      final through = currentObservedThrough;
      explanations.add(
        through == null
            ? 'Current usage is projected to ${currentForecastKwh.toStringAsFixed(1)} kWh '
                'from $currentObservedDays observed days this month.'
            : 'Based on ${currentObservedKwh!.toStringAsFixed(1)} kWh over '
                '$currentObservedDays observed days through ${_formatDate(through)}, '
                'month-end usage is projected at ${currentForecastKwh.toStringAsFixed(1)} kWh.',
      );
    } else {
      explanations.add(
        'A current-month projection is unavailable because there is no meter-based '
        'consumption recorded for this month.',
      );
    }
    if (completeMonths.length == 1) {
      explanations.add(
        'This forecast is less reliable because only one completed month is available.',
      );
    } else if (completeMonths.length < 2) {
      explanations.add(
        'At least two completed months are needed to forecast future months.',
      );
    }
    final warning = tariffWarning;
    if (warning != null) explanations.add(warning);

    return ForecastResult(
      currentMonth: currentMonth,
      currentMonthObservedKwh: currentObservedKwh,
      currentMonthForecastKwh: currentForecastKwh,
      currentMonthBill: currentBill,
      currentMonthObservedThrough: currentObservedThrough,
      previousMonthKwh:
          previousUsage?.coveredDays == _daysInMonth(previousMonth)
              ? previousUsage!.kwh
              : null,
      previousMonthBill: previousBillAmount,
      previousMonthBillSource: previousBillRecord?.source,
      averageMonthlyKwh: averageMonthlyKwh,
      completedHistoryMonths: completeMonths.length,
      currentMonthObservedDays: currentObservedDays,
      confidence: confidence,
      trend: trend,
      nextMonthKwh: nextMonthKwh,
      nextMonthBill: nextMonthBill,
      nextThreeMonthsKwh: nextThreeMonthsKwh,
      nextThreeMonthsBill: nextThreeMonthsBill,
      tariffWarning: tariffWarning,
      explanation: explanations,
      historicalConsumption: historyConsumptionPoints,
      historicalBills: historyBillPoints,
      forecastConsumption: forecastConsumptionPoints,
      forecastBills: forecastBillPoints,
    );
  }

  static void _addMeterHistory(
    Map<DateTime, _MonthUsage> usageByMonth,
    List<ConsumptionHistory> history,
    DateTime today,
  ) {
    final byMonth = <DateTime, List<ConsumptionHistory>>{};
    for (final record in history.where((item) => item.source == 'meter')) {
      if (_date(record.date).isAfter(today)) continue;
      final month = DateTime(record.date.year, record.date.month);
      byMonth.putIfAbsent(month, () => []).add(record);
    }

    for (final entry in byMonth.entries) {
      if (usageByMonth[entry.key]?.hasData == true) continue;
      final records = [...entry.value]
        ..sort((a, b) => a.date.compareTo(b.date));
      final monthlyRecords =
          records.where((record) => record.monthlyConsumption > 0).toList();
      if (monthlyRecords.isNotEmpty) {
        final record = monthlyRecords.last;
        _validateUnits(record.monthlyConsumption, 'Meter history');
        final monthEnd = DateTime(entry.key.year, entry.key.month + 1, 0);
        final observedEnd = _date(record.date).isAfter(monthEnd)
            ? monthEnd
            : _date(record.date);
        if (observedEnd.isBefore(entry.key)) continue;
        final bucket = usageByMonth.putIfAbsent(entry.key, _MonthUsage.new);
        bucket.add(
          record.monthlyConsumption,
          entry.key,
          observedEnd,
          source: 'Meter history',
        );
        continue;
      }

      final bucket = usageByMonth.putIfAbsent(entry.key, _MonthUsage.new);
      for (final record in records) {
        _validateUnits(record.dailyConsumption, 'Meter history');
        final date = _date(record.date);
        if (date.year == entry.key.year && date.month == entry.key.month) {
          bucket.add(record.dailyConsumption, date, date,
              source: 'Meter history');
        }
      }
    }
  }

  static void _allocate(
    Map<DateTime, _MonthUsage> usageByMonth,
    DateTime start,
    DateTime end,
    double units, {
    bool onlyWhenMissing = false,
  }) {
    if (end.isBefore(start)) return;
    final duration = end.difference(start).inDays + 1;
    var month = DateTime(start.year, start.month);
    final finalMonth = DateTime(end.year, end.month);
    while (!month.isAfter(finalMonth)) {
      final monthEnd = DateTime(month.year, month.month + 1, 0);
      final overlapStart = start.isAfter(month) ? start : month;
      final overlapEnd = end.isBefore(monthEnd) ? end : monthEnd;
      if (!overlapEnd.isBefore(overlapStart)) {
        final bucket = usageByMonth.putIfAbsent(month, _MonthUsage.new);
        if (!onlyWhenMissing || !bucket.hasData) {
          final days = overlapEnd.difference(overlapStart).inDays + 1;
          bucket.add(
            units * days / duration,
            overlapStart,
            overlapEnd,
            source: onlyWhenMissing ? 'Saved bill' : 'Meter readings',
          );
        }
      }
      month = DateTime(month.year, month.month + 1);
    }
  }

  static _TariffSelection _selectTariff(
    List<TariffSlab> tariffs,
    DateTime now,
  ) {
    if (tariffs.isEmpty) {
      return const _TariffSelection(
        warning:
            'No active tariff is available; a bill forecast cannot be calculated.',
      );
    }
    final today = _date(now);
    final eligible = tariffs.where((slab) {
      final effective = slab.effectiveDate;
      final expiry = slab.expiryDate;
      return (effective == null || !_date(effective).isAfter(today)) &&
          (expiry == null || !_date(expiry).isBefore(today));
    }).toList();
    if (eligible.isEmpty) {
      final upcoming = tariffs
          .map((slab) => slab.effectiveDate)
          .whereType<DateTime>()
          .where((date) => _date(date).isAfter(today))
          .toList()
        ..sort();
      if (upcoming.isNotEmpty) {
        return _TariffSelection(
          warning:
              'The configured tariff is not effective until ${_formatDate(upcoming.first)}.',
        );
      }
      final expiries = tariffs
          .map((slab) => slab.expiryDate)
          .whereType<DateTime>()
          .toList()
        ..sort((a, b) => b.compareTo(a));
      if (expiries.isEmpty) {
        return const _TariffSelection(
          warning: 'No valid tariff is available for the current date.',
        );
      }
      return _TariffSelection(
        warning: 'The configured tariff expired on '
            '${_formatDate(expiries.first)}.',
      );
    }

    final configurations = <String, List<TariffSlab>>{};
    for (final slab in eligible) {
      final key = [
        slab.provider ?? '',
        slab.region ?? '',
        slab.effectiveDate?.toIso8601String() ?? '',
        slab.expiryDate?.toIso8601String() ?? '',
        slab.calculationMethod.toLowerCase(),
      ].join('|');
      configurations.putIfAbsent(key, () => []).add(slab);
    }
    final selected = configurations.values.toList()
      ..sort((a, b) {
        final aDate = a.first.effectiveDate;
        final bDate = b.first.effectiveDate;
        if (aDate == null) return bDate == null ? 0 : -1;
        if (bDate == null) return 1;
        return bDate.compareTo(aDate);
      });
    final slabs = selected.first..sort((a, b) => a.minKwh.compareTo(b.minKwh));
    final warning = slabs.first.expiryDate == null
        ? slabs.first.effectiveDate == null
            ? 'The selected tariff has no effective or expiry date; confirm that its rates are current.'
            : 'Tariff expiry is not recorded; confirm that the rates are still current.'
        : null;
    return _TariffSelection(slabs: slabs, warning: warning);
  }

  static List<ForecastChartPoint> _billPoints(
    List<BillRecord> bills,
    DateTime currentMonth,
  ) {
    final byMonth = <DateTime, BillRecord>{};
    for (final bill in bills) {
      final month =
          DateTime(bill.billingPeriodEnd.year, bill.billingPeriodEnd.month);
      if (!month.isBefore(currentMonth)) continue;
      final existing = byMonth[month];
      if (existing == null ||
          bill.billingPeriodEnd.isAfter(existing.billingPeriodEnd)) {
        byMonth[month] = bill;
      }
    }
    final months = byMonth.keys.toList()..sort();
    return months
        .map((month) => ForecastChartPoint(
              month: month,
              value:
                  byMonth[month]!.actualBillAmount ?? byMonth[month]!.totalBill,
              isForecast: false,
              source: byMonth[month]!.source == 'estimate'
                  ? 'Saved estimate'
                  : 'Saved bill',
            ))
        .toList();
  }

  static ConsumptionTrend _trend(double previous, double latest) {
    if (previous == 0) {
      return latest == 0
          ? ConsumptionTrend.stable
          : ConsumptionTrend.increasing;
    }
    final change = (latest - previous) / previous;
    if (change > 0.03) return ConsumptionTrend.increasing;
    if (change < -0.03) return ConsumptionTrend.decreasing;
    return ConsumptionTrend.stable;
  }

  static ForecastConfidence _confidence(int historyMonths, bool hasCurrent) {
    if (historyMonths >= 4) return ForecastConfidence.high;
    if (historyMonths >= 2) return ForecastConfidence.moderate;
    if (historyMonths == 1 || hasCurrent) return ForecastConfidence.low;
    return ForecastConfidence.insufficient;
  }

  static void _validateUnits(double units, String source) {
    if (!units.isFinite || units < 0) {
      throw ArgumentError('$source consumption must be non-negative.');
    }
  }

  static DateTime _date(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static int _daysInMonth(DateTime month) =>
      DateTime(month.year, month.month + 1, 0).day;

  static String _formatDate(DateTime date) =>
      '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
}

class _TariffSelection {
  const _TariffSelection({this.slabs, this.warning});

  final List<TariffSlab>? slabs;
  final String? warning;
}

class _MonthUsage {
  double kwh = 0;
  String source = 'Meter readings';
  final List<_DateInterval> _intervals = [];
  DateTime? latestObservedDate;

  bool get hasData => _intervals.isNotEmpty;

  int get coveredDays {
    if (_intervals.isEmpty) return 0;
    final intervals = [..._intervals]
      ..sort((a, b) => a.start.compareTo(b.start));
    var start = intervals.first.start;
    var end = intervals.first.end;
    var days = 0;
    for (final interval in intervals.skip(1)) {
      if (!interval.start.isAfter(end.add(const Duration(days: 1)))) {
        if (interval.end.isAfter(end)) end = interval.end;
      } else {
        days += end.difference(start).inDays + 1;
        start = interval.start;
        end = interval.end;
      }
    }
    return days + end.difference(start).inDays + 1;
  }

  void add(
    double units,
    DateTime start,
    DateTime end, {
    required String source,
  }) {
    kwh += units;
    this.source = source;
    _intervals.add(_DateInterval(start, end));
    if (latestObservedDate == null || end.isAfter(latestObservedDate!)) {
      latestObservedDate = end;
    }
  }
}

class _DateInterval {
  const _DateInterval(this.start, this.end);

  final DateTime start;
  final DateTime end;
}
