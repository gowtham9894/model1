import '../../data/models/appliance.dart';

abstract final class ApplianceMetrics {
  static double totalMonthlyKwh(Iterable<Appliance> appliances) =>
      appliances.fold<double>(
        0,
        (total, appliance) => total + appliance.monthlyKwh,
      );

  static double totalDailyKwh(Iterable<Appliance> appliances) =>
      appliances.fold<double>(
        0,
        (total, appliance) => total + appliance.dailyKwh,
      );

  static Appliance? highestConsumer(Iterable<Appliance> appliances) {
    final active = appliances.where((appliance) => appliance.isEnabled).toList();
    if (active.isEmpty) return null;
    return active.reduce(
      (highest, appliance) =>
          appliance.monthlyKwh > highest.monthlyKwh ? appliance : highest,
    );
  }

  static List<Appliance> filter(
    Iterable<Appliance> appliances, {
    String search = '',
    ApplianceCategory? category,
    bool? isActive,
  }) {
    final query = search.trim().toLowerCase();
    return appliances.where((appliance) {
      if (query.isNotEmpty &&
          !appliance.name.toLowerCase().contains(query) &&
          !appliance.category.label.toLowerCase().contains(query)) {
        return false;
      }
      if (category != null && appliance.category != category) return false;
      if (isActive != null && appliance.isEnabled != isActive) return false;
      return true;
    }).toList();
  }
}
