# Home Management – PowerPlan

PowerPlan is an offline-first Flutter application for tracking household
appliances and meter readings, estimating electricity bills, forecasting
consumption, reviewing energy-saving recommendations, and exporting reports.

## Features

- Appliance inventory and estimated monthly consumption.
- Meter-reading history with validation and usage trends.
- Bill estimates using configured progressive or flat tariff slabs.
- Consumption and bill forecasts based on recorded history.
- Appliance-based energy-saving recommendations.
- Reports with CSV and PDF export.
- Household, billing, theme, and notification preference settings.
- Local backup export and confirmed local-data clearing.

Notification preferences are saved, but this build does not schedule
notifications. Safe backup restore is not implemented. Reports and bill
forecasts depend on available local records; forecasts do not replace utility
bills.

## Architecture and technology

The app uses a feature-oriented Flutter structure. Screens consume repositories
and calculation services; SQLite repositories persist appliances, readings,
tariffs, bills, household data, and recommendations. SharedPreferences stores
application settings such as billing preferences and theme mode. The same
Flutter UI supports Android and web, with conditional database and export
implementations.

All application data is stored locally. There is no account, cloud sync, or
remote database. Sample appliance, meter, and tariff data are initialized on
first launch for the offline demo; explicitly clearing data suppresses a later
sample-data reseed.

## Requirements and setup

- Flutter SDK compatible with Dart `>=3.4.0 <4.0.0`.
- Android SDK for Android builds (Flutter's current default minimum is API 24).

From `Source-Code/`:

```powershell
flutter pub get
flutter run
```

For the web build:

```powershell
flutter run -d chrome
```

## Testing and Android builds

From `Source-Code/`:

```powershell
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The final audit on 2026-12-26 reported no analyzer issues and 62 passing tests.
One SQLite FFI integration test is skipped on Windows because the environment's
Application Control policy blocks the generated `sqlite3.dll`. PDF tests emit
font-support warnings for some Unicode glyphs.

The Android debug APK build was blocked because no Android SDK is configured or
installed in the audit environment; no APK was produced. After configuring a
production keystore, build a release APK with:

```powershell
flutter build apk --release
```

Expected output: `build/app/outputs/flutter-apk/app-release.apk`.

The Android release build currently uses Flutter's debug signing configuration.
This is not suitable for Play Store or production distribution; configure a
private production keystore outside source control before publishing. The
Android application ID is still the Flutter template value
`com.example.home_management` and should be replaced with the owner's unique ID
before release.

## Known limitations

- Native or web notification scheduling and permission prompts are unavailable.
- Backup restore is intentionally unavailable; only JSON backup export exists.
- The Windows SQLite FFI integration tests cannot execute under the current
  machine policy.
- The current Android application ID is a template placeholder, and production
  signing is not configured.
- The launcher icons are still Flutter template artwork.
