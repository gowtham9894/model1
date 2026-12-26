import '../models/notification_settings.dart';

enum NotificationSupport { supported, unsupportedWeb, permissionDenied }

class NotificationPermissionResult {
  const NotificationPermissionResult({
    required this.support,
    required this.message,
  });

  final NotificationSupport support;
  final String message;
}

/// Platform-safe notification facade. No background service or package is
/// claimed on platforms that do not provide a supported notification plugin.
class PowerPlanNotificationService {
  const PowerPlanNotificationService();

  Future<NotificationPermissionResult> requestPermission(
    NotificationSettings settings,
  ) async {
    // Web and packages without a notification plugin are deliberately
    // unsupported here. The user's independent preference switches remain
    // valid locally and will be respected by any future native scheduler.
    return const NotificationPermissionResult(
      support: NotificationSupport.unsupportedWeb,
      message: 'Notifications are not supported by this web build.',
    );
  }

  bool scheduleIsAllowed(NotificationSettings settings, String type) =>
      switch (type) {
        'bill' => settings.billReminders,
        'meter' => settings.meterReadingReminders,
        'high_consumption' => settings.highConsumptionAlerts,
        'monthly_summary' => settings.monthlySummaries,
        'energy_saving' => settings.energySavingReminders,
        _ => false,
      };

  Future<void> cancelAll() async {}

  Future<void> reschedule(
    NotificationSettings settings,
  ) async {
    if (!settings.billReminders &&
        !settings.meterReadingReminders &&
        !settings.highConsumptionAlerts &&
        !settings.monthlySummaries &&
        !settings.energySavingReminders) {
      await cancelAll();
    }
  }
}
