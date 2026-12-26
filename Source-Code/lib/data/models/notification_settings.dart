class NotificationSettings {
  const NotificationSettings({
    this.billReminders = true,
    this.meterReadingReminders = true,
    this.highConsumptionAlerts = true,
    this.monthlySummaries = false,
    this.energySavingReminders = true,
  });

  final bool billReminders;
  final bool meterReadingReminders;
  final bool highConsumptionAlerts;
  final bool monthlySummaries;
  final bool energySavingReminders;

  NotificationSettings copyWith({
    bool? billReminders,
    bool? meterReadingReminders,
    bool? highConsumptionAlerts,
    bool? monthlySummaries,
    bool? energySavingReminders,
  }) =>
      NotificationSettings(
        billReminders: billReminders ?? this.billReminders,
        meterReadingReminders:
            meterReadingReminders ?? this.meterReadingReminders,
        highConsumptionAlerts:
            highConsumptionAlerts ?? this.highConsumptionAlerts,
        monthlySummaries: monthlySummaries ?? this.monthlySummaries,
        energySavingReminders:
            energySavingReminders ?? this.energySavingReminders,
      );

  Map<String, Object> toJson() => {
        'billReminders': billReminders,
        'meterReadingReminders': meterReadingReminders,
        'highConsumptionAlerts': highConsumptionAlerts,
        'monthlySummaries': monthlySummaries,
        'energySavingReminders': energySavingReminders,
      };

  factory NotificationSettings.fromJson(Map<String, Object?> json) =>
      NotificationSettings(
        billReminders: json['billReminders'] as bool? ?? true,
        meterReadingReminders: json['meterReadingReminders'] as bool? ?? true,
        highConsumptionAlerts: json['highConsumptionAlerts'] as bool? ?? true,
        monthlySummaries: json['monthlySummaries'] as bool? ?? false,
        energySavingReminders: json['energySavingReminders'] as bool? ?? true,
      );
}
