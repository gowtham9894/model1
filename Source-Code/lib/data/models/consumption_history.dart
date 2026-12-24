class ConsumptionHistory {
  const ConsumptionHistory({
    required this.id,
    required this.date,
    required this.dailyConsumption,
    this.monthlyConsumption = 0,
    required this.source,
    this.applianceId,
    this.meterReadingId,
  });

  final String id;
  final DateTime date;
  final double dailyConsumption;
  final double monthlyConsumption;
  final String source;
  final String? applianceId;
  final String? meterReadingId;

  void validate() {
    if (dailyConsumption < 0 ||
        !dailyConsumption.isFinite ||
        monthlyConsumption < 0 ||
        !monthlyConsumption.isFinite) {
      throw ArgumentError('Consumption values must be non-negative.');
    }
    if (source != 'meter' && source != 'appliance_estimate') {
      throw ArgumentError('Source must be meter or appliance_estimate.');
    }
  }
}
