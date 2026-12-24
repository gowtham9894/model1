/// Categories for household electrical appliances.
enum ApplianceCategory {
  cooling,
  heating,
  kitchen,
  laundry,
  lighting,
  entertainment,
  other,
}

/// Household appliance model with estimated monthly kWh consumption.
class Appliance {
  const Appliance({
    required this.id,
    required this.name,
    required this.category,
    required this.watts,
    required this.dailyHours,
    this.daysPerMonth = 30,
    this.quantity = 1,
    this.isEnabled = true,
  });

  final String id;
  final String name;
  final ApplianceCategory category;
  final double watts;
  final double dailyHours;
  final int daysPerMonth;
  final int quantity;
  final bool isEnabled;

  double get monthlyKwh =>
      isEnabled ? (watts * dailyHours * daysPerMonth * quantity) / 1000.0 : 0.0;
}
