import 'package:flutter/material.dart';

/// Categories for household electrical appliances.
enum ApplianceCategory {
  cooling('Cooling', Icons.ac_unit),
  heating('Heating', Icons.local_fire_department),
  kitchen('Kitchen', Icons.kitchen),
  laundry('Laundry', Icons.local_laundry_service),
  lighting('Lighting', Icons.lightbulb),
  entertainment('Entertainment', Icons.tv),
  other('Other', Icons.devices_other);

  const ApplianceCategory(this.label, this.icon);

  final String label;
  final IconData icon;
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

  double get dailyKwh =>
      isEnabled ? (watts * dailyHours * quantity) / 1000.0 : 0.0;

  Appliance copyWith({
    String? id,
    String? name,
    ApplianceCategory? category,
    double? watts,
    double? dailyHours,
    int? daysPerMonth,
    int? quantity,
    bool? isEnabled,
  }) {
    return Appliance(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      watts: watts ?? this.watts,
      dailyHours: dailyHours ?? this.dailyHours,
      daysPerMonth: daysPerMonth ?? this.daysPerMonth,
      quantity: quantity ?? this.quantity,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category.name,
        'watts': watts,
        'dailyHours': dailyHours,
        'daysPerMonth': daysPerMonth,
        'quantity': quantity,
        'isEnabled': isEnabled,
      };

  factory Appliance.fromJson(Map<String, dynamic> json) => Appliance(
        id: json['id'] as String,
        name: json['name'] as String,
        category: ApplianceCategory.values.firstWhere(
          (c) => c.name == json['category'],
          orElse: () => ApplianceCategory.other,
        ),
        watts: (json['watts'] as num).toDouble(),
        dailyHours: (json['dailyHours'] as num).toDouble(),
        daysPerMonth: (json['daysPerMonth'] as num?)?.toInt() ?? 30,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        isEnabled: json['isEnabled'] as bool? ?? true,
      );
}
