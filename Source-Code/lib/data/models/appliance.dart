import 'package:flutter/material.dart';

/// Categories for household electrical appliances.
enum ApplianceCategory {
  airConditioner('Air Conditioner', Icons.ac_unit),
  refrigerator('Refrigerator', Icons.kitchen),
  television('Television', Icons.tv),
  washingMachine('Washing Machine', Icons.local_laundry_service),
  ceilingFan('Ceiling Fan', Icons.air),
  lighting('Lighting', Icons.lightbulb),
  waterHeater('Water Heater', Icons.local_fire_department),
  computer('Computer', Icons.computer),
  waterPump('Water Pump', Icons.water),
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
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final ApplianceCategory category;
  final double watts;
  final double dailyHours;
  final int daysPerMonth;
  final int quantity;
  final bool isEnabled;
  final DateTime? createdAt;
  final DateTime? updatedAt;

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
    DateTime? createdAt,
    DateTime? updatedAt,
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
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  void validate() {
    if (name.trim().isEmpty) {
      throw ArgumentError('Appliance name cannot be empty.');
    }
    if (!watts.isFinite || watts <= 0) {
      throw ArgumentError('Wattage must be positive.');
    }
    if (quantity <= 0) {
      throw ArgumentError('Quantity must be positive.');
    }
    if (!dailyHours.isFinite || dailyHours < 0 || dailyHours > 24) {
      throw ArgumentError('Daily usage must be between 0 and 24 hours.');
    }
    if (daysPerMonth < 1 || daysPerMonth > 31) {
      throw ArgumentError('Monthly usage days must be between 1 and 31.');
    }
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
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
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
        createdAt: json['createdAt'] == null
            ? null
            : DateTime.parse(json['createdAt'] as String),
        updatedAt: json['updatedAt'] == null
            ? null
            : DateTime.parse(json['updatedAt'] as String),
      );
}
