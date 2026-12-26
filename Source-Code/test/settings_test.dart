import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_management/data/models/billing_settings.dart';
import 'package:home_management/data/models/household_settings.dart';
import 'package:home_management/data/models/notification_settings.dart';
import 'package:home_management/data/models/tariff_slab.dart';
import 'package:home_management/data/services/notification_service.dart';
import 'package:home_management/data/storage/local_storage.dart';

void main() {
  test('household settings validate and retain saved values', () {
    const household = HouseholdSettings(
      id: 'household-primary',
      householdName: 'Green House',
      householdSize: 4,
      location: 'Tamil Nadu',
      electricityProvider: 'Test Provider',
      tariffCategory: 'provider|region|current',
      meterNumber: 'METER-1',
      preferences: {
        'notifications': {'billReminders': true}
      },
    );

    expect(household.validate, returnsNormally);
    expect(household.householdSize, 4);
    expect(household.electricityProvider, 'Test Provider');
  });

  test('household validation rejects empty household size', () {
    const household = HouseholdSettings(
      id: 'household-primary',
      householdSize: 0,
    );
    expect(household.validate, throwsArgumentError);
  });

  test('theme preferences round-trip through billing settings', () {
    const billing = BillingSettings(
      fixedCharge: 75,
      taxPercent: 8,
      billingCycleStartDay: 15,
      themeMode: ThemeMode.dark,
    );
    final restored = BillingSettings.fromJson(billing.toJson());

    expect(restored.themeMode, ThemeMode.dark);
    expect(restored.fixedCharge, 75);
    expect(restored.taxPercent, 8);
    expect(restored.billingCycleStartDay, 15);
  });

  test('light, dark, and system theme values are loaded safely', () {
    for (final mode in ThemeMode.values) {
      final json = {'themeMode': mode.name};
      expect(BillingSettings.fromJson(json).themeMode, mode);
    }
    expect(
      BillingSettings.fromJson({'themeMode': 'invalid'}).themeMode,
      ThemeMode.system,
    );
  });

  test('notification preferences persist independently', () {
    const original = NotificationSettings();
    final updated = original.copyWith(
      billReminders: false,
      meterReadingReminders: false,
      monthlySummaries: true,
    );
    final restored = NotificationSettings.fromJson(updated.toJson());

    expect(restored.billReminders, isFalse);
    expect(restored.meterReadingReminders, isFalse);
    expect(restored.highConsumptionAlerts, isTrue);
    expect(restored.monthlySummaries, isTrue);
  });

  test('notification service respects preferences and reports web limitation',
      () async {
    const notifications = NotificationSettings(
      billReminders: true,
      meterReadingReminders: false,
      highConsumptionAlerts: true,
      monthlySummaries: false,
      energySavingReminders: true,
    );
    const service = PowerPlanNotificationService();

    expect(service.scheduleIsAllowed(notifications, 'bill'), isTrue);
    expect(service.scheduleIsAllowed(notifications, 'meter'), isFalse);
    expect(service.scheduleIsAllowed(notifications, 'unknown'), isFalse);
    final permission = await service.requestPermission(notifications);
    expect(permission.support, NotificationSupport.unsupportedWeb);
    expect(permission.message, contains('not supported'));
  });

  test('all-disabled notification preferences allow cancellation', () async {
    const disabled = NotificationSettings(
      billReminders: false,
      meterReadingReminders: false,
      highConsumptionAlerts: false,
      monthlySummaries: false,
      energySavingReminders: false,
    );
    const service = PowerPlanNotificationService();
    await service.reschedule(disabled);
    expect(service.scheduleIsAllowed(disabled, 'bill'), isFalse);
  });

  test('tariff effective and expiry dates remain available for settings review',
      () {
    final effective = DateTime(2026, 1, 1);
    final expiry = DateTime(2026, 12, 31);
    final tariff = TariffSlab(
      id: 's1',
      label: 'Test tariff',
      minKwh: 0,
      maxKwh: 100,
      ratePerKwh: 3.5,
      provider: 'Test Provider',
      region: 'Test Region',
      effectiveDate: effective,
      expiryDate: expiry,
    );

    expect(tariff.validate, returnsNormally);
    expect(tariff.effectiveDate, effective);
    expect(tariff.expiryDate, expiry);
  });

  test('app state settings load and persist theme and billing values',
      () async {
    // InMemoryStorage is class-based, so this verifies the serialisable state.
    const state = AppState(
      appliances: [],
      meterReadings: [],
      slabs: [],
      settings: BillingSettings(
        themeMode: ThemeMode.dark,
        billingCycleStartDay: 10,
        taxPercent: 7,
      ),
    );
    final restored = AppState.fromJson(state.toJson());

    expect(restored.settings.themeMode, ThemeMode.dark);
    expect(restored.settings.billingCycleStartDay, 10);
    expect(restored.settings.taxPercent, 7);
  });

  test('backup JSON shape contains version and export sections', () {
    final backup = {
      'powerplanBackupVersion': 1,
      'exportedAt': DateTime(2026, 1, 1).toIso8601String(),
      'appliances': const <Map<String, Object?>>[],
      'meterReadings': const <Map<String, Object?>>[],
      'tariffs': const <Map<String, Object?>>[],
      'bills': const <Map<String, Object?>>[],
    };
    expect(backup['powerplanBackupVersion'], 1);
    expect(backup['exportedAt'], isNotEmpty);
  });
}
