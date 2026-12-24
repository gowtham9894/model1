import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/appliance.dart';
import '../models/billing_settings.dart';
import '../models/meter_reading.dart';
import '../models/tariff_slab.dart';

/// Abstract offline-first storage contract.
abstract class LocalStorage {
  Future<String?> readState();
  Future<void> writeState(String json);
  Future<void> clear();
}

/// Shared-preferences backed storage (works on Android and Web localStorage).
class SharedPreferencesStorage implements LocalStorage {
  static const stateKey = 'home_mgmt_state_v1';

  @override
  Future<String?> readState() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(stateKey);
  }

  @override
  Future<void> writeState(String json) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(stateKey, json);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(stateKey);
  }
}

/// Deterministic in-memory storage used by unit and widget tests.
class InMemoryStorage implements LocalStorage {
  String? data;
  int writeCount = 0;

  @override
  Future<String?> readState() async => data;

  @override
  Future<void> writeState(String json) async {
    data = json;
    writeCount++;
  }

  @override
  Future<void> clear() async {
    data = null;
    writeCount++;
  }
}

/// Complete serialisable application state.
class AppState {
  const AppState({
    required this.appliances,
    required this.meterReadings,
    required this.slabs,
    required this.settings,
  });

  final List<Appliance> appliances;
  final List<MeterReading> meterReadings;
  final List<TariffSlab> slabs;
  final BillingSettings settings;

  String toJson() => jsonEncode({
        'version': 1,
        'appliances': appliances.map((a) => a.toJson()).toList(),
        'meterReadings': meterReadings.map((r) => r.toJson()).toList(),
        'slabs': slabs.map((s) => s.toJson()).toList(),
        'settings': settings.toJson(),
      });

  factory AppState.fromJson(String source) {
    final map = jsonDecode(source) as Map<String, dynamic>;
    return AppState(
      appliances: (map['appliances'] as List<dynamic>? ?? [])
          .map((e) => Appliance.fromJson(e as Map<String, dynamic>))
          .toList(),
      meterReadings: (map['meterReadings'] as List<dynamic>? ?? [])
          .map((e) => MeterReading.fromJson(e as Map<String, dynamic>))
          .toList(),
      slabs: (map['slabs'] as List<dynamic>? ?? [])
          .map((e) => TariffSlab.fromJson(e as Map<String, dynamic>))
          .toList(),
      settings: BillingSettings.fromJson(
        (map['settings'] as Map<String, dynamic>? ?? const {}),
      ),
    );
  }
}
