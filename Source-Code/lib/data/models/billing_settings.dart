import 'package:flutter/material.dart';

/// User-configurable billing cycle, currency, tax, and theme settings.
class BillingSettings {
  const BillingSettings({
    this.currencySymbol = '₹',
    this.fixedCharge = 50.0,
    this.taxPercent = 5.0,
    this.billingCycleStartDay = 1,
    this.themeMode = ThemeMode.system,
  });

  final String currencySymbol;
  final double fixedCharge;
  final double taxPercent;
  final int billingCycleStartDay;
  final ThemeMode themeMode;

  BillingSettings copyWith({
    String? currencySymbol,
    double? fixedCharge,
    double? taxPercent,
    int? billingCycleStartDay,
    ThemeMode? themeMode,
  }) {
    return BillingSettings(
      currencySymbol: currencySymbol ?? this.currencySymbol,
      fixedCharge: fixedCharge ?? this.fixedCharge,
      taxPercent: taxPercent ?? this.taxPercent,
      billingCycleStartDay: billingCycleStartDay ?? this.billingCycleStartDay,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'currencySymbol': currencySymbol,
        'fixedCharge': fixedCharge,
        'taxPercent': taxPercent,
        'billingCycleStartDay': billingCycleStartDay,
        'themeMode': themeMode.name,
      };

  factory BillingSettings.fromJson(Map<String, dynamic> json) {
    final themeName = json['themeMode'] as String? ?? 'system';
    return BillingSettings(
      currencySymbol: json['currencySymbol'] as String? ?? '₹',
      fixedCharge: (json['fixedCharge'] as num?)?.toDouble() ?? 50.0,
      taxPercent: (json['taxPercent'] as num?)?.toDouble() ?? 5.0,
      billingCycleStartDay: (json['billingCycleStartDay'] as num?)?.toInt() ?? 1,
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == themeName,
        orElse: () => ThemeMode.system,
      ),
    );
  }
}
