# Implementation Plan — Home Management

## 1. Goal

Restated from the project **Statement** and **Outcome**:

- **App name:** Home Management
- **Package ID (planned):** `com.example.home_management`
- **Working folder:** `Source-Code/` (all Flutter commands run from here)
- **Statement:** A home electricity analyser that estimates the monthly bill from appliance usage and local tariff slabs. Users log meter readings, see which appliances consume the most, receive tips to avoid crossing a higher-priced slab, and get a forecast before the bill arrives.
- **Outcome:** Households lower electricity bills and avoid surprise slab jumps by using appliance-level insights, meter logging, and monthly bill forecasts to cut consumption.
- **Scope note:** Offline-first, no login required, Material 3 with Light + Dark themes, targeting Android and Web (Chrome preview on port `8080`).

---

## 2. Screens & Bottom Navigation

Material 3 `NavigationBar` with 5 destinations:

| Tab | Icon | Screen | One-line Description |
|---|---|---|---|
| **Dashboard** | `home` | `DashboardScreen` | Shows estimated monthly bill, active tariff slab gauge, projected month-end cost, top 3 consuming appliances, and a quick-log meter button. |
| **Appliances** | `bolt` | `AppliancesScreen` | Manages household appliances with monthly kWh/cost ranking, category filtering, consumption bar chart, and add/edit/delete forms. |
| **Meters** | `speed` | `MetersScreen` | Logs periodic electricity meter readings, computes kWh deltas and daily burn rate, and displays a usage trend chart. |
| **Forecast** | `insights` | `ForecastScreen` | Forecasts month-end kWh and bill against slab thresholds, flags slab-jump risk, lists actionable saving tips, and supports interactive "what-if" reductions. |
| **Settings** | `settings` | `SettingsScreen` | Configures editable local tariff slabs, fixed charge, tax %, currency, billing cycle start day, Light/Dark/System theme, and sample-data reset. |

Modal bottom sheets (no extra nav tabs):
- `ApplianceFormSheet` — create/edit an appliance (name, category, wattage, daily hours, days/month, quantity).
- `MeterReadingSheet` — log/edit a meter reading (date, kWh value, optional note, optional meter-reset flag).
- `SlabEditorSheet` — add/edit/delete a tariff slab tier.

---

## 3. Data Model & Offline-First Persistence

### Core Models (`lib/data/models/`)

- **`Appliance`**: `id`, `name`, `category` (Cooling, Heating, Kitchen, Laundry, Lighting, Entertainment, Other), `watts`, `dailyHours`, `daysPerMonth`, `quantity`, `isEnabled`.
  - Derived: `monthlyKwh = (watts * dailyHours * daysPerMonth * quantity) / 1000.0`.
- **`MeterReading`**: `id`, `readingKwh`, `recordedAt` (`DateTime`), `note`, `isMeterReset`.
  - Derived between consecutive readings: `deltaKwh`, `elapsedDays`, `dailyAverageKwh`.
- **`TariffSlab`**: `id`, `label`, `minKwh`, `maxKwh` (`null` for open-ended top slab), `ratePerKwh`.
- **`BillingSettings`**: `currencySymbol` (default `₹`), `fixedCharge`, `taxPercent`, `billingCycleStartDay` (1–28), `themeMode` (`system`, `light`, `dark`).

### Calculation & Insight Services (`lib/data/services/`)

- **`BillCalculator`**: Pure Dart progressive slab engine — breaks total kWh across ordered `TariffSlab` tiers, computes per-slab charge, subtotal, fixed charge, tax, total bill, current slab, effective rate/kWh, and remaining kWh headroom before the next slab jump.
- **`ForecastEngine`**: Computes projected month-end kWh using logged meter pace when at least 2 readings fall in the cycle (blended with appliance estimates if early in the cycle), projects bill and slab tier, and classifies risk (`Safe`, `Near Slab Jump`, `Will Cross Slab`).
- **`TipsEngine`**: Generates ranked, actionable tips tied to the user's highest-consuming appliances and exact headroom to the next slab boundary (e.g., *"Reduce Living Room AC by 1.0 h/day to save ~45 kWh and avoid Slab 4"*).

### Local Persistence (`lib/data/storage/`)

- **Approach:** Offline-first JSON storage behind an abstract `LocalStorage` interface.
  - Production implementation: `SharedPreferencesStorage` (using `shared_preferences`, which works cleanly on both Android and Web `localStorage`).
  - Test implementation: `InMemoryStorage` (deterministic unit/widget tests without platform channels).
- **Schema version key:** `home_mgmt_state_v1` storing serialized appliances, meter readings, tariff slabs, and billing settings.
- **First-run seeding:** `seed_data.dart` populates a realistic sample household (8–10 common appliances, 5 sample meter readings across the current cycle, and 4 progressive domestic tariff slabs) that users can freely edit or reset.
- **Dependencies kept minimal:** `shared_preferences` (plus Flutter SDK / Material 3). Charts use lightweight `CustomPainter` widgets so there are no cross-platform rendering conflicts or heavy package locks.

---

## 4. Theme & File Structure

### Theme (Material 3, Light + Dark)

- Seed color: Energy Teal (`#0F766E`) via `ColorScheme.fromSeed` for both `Brightness.light` and `Brightness.dark`.
- Semantic slab status accents:
  - Safe / headroom available: Emerald (`#15803D` light / `#4ADE80` dark)
  - Approaching slab limit (≤15% headroom): Amber (`#B45309` light / `#FBBF24` dark)
  - Slab jump projected / exceeded: Coral Red (`#B91C1C` light / `#F87171` dark)
- Typography: Material 3 default scale with tabular numerals (`FontFeature.tabularFigures()`) for meter values, kWh, and currency amounts.
- Layout: Responsive `ConstrainedBox` (max content width ~720 px on wide Chrome viewports) so web screenshots and mobile phones both look crisp.

### `Source-Code/lib/` Structure

```text
Source-Code/lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/
│   │   ├── app_colors.dart
│   │   └── app_theme.dart
│   ├── utils/
│   │   └── formatters.dart
│   └── widgets/
│       ├── empty_state.dart
│       ├── metric_card.dart
│       └── slab_badge.dart
├── data/
│   ├── models/
│   │   ├── appliance.dart
│   │   ├── billing_settings.dart
│   │   ├── meter_reading.dart
│   │   └── tariff_slab.dart
│   ├── services/
│   │   ├── bill_calculator.dart
│   │   ├── forecast_engine.dart
│   │   └── tips_engine.dart
│   └── storage/
│       ├── local_storage.dart
│       └── seed_data.dart
├── state/
│   └── app_controller.dart
└── features/
    ├── navigation/
    │   └── main_shell.dart
    ├── dashboard/
    │   ├── dashboard_screen.dart
    │   └── widgets/
    │       ├── slab_gauge_card.dart
    │       └── top_appliances_card.dart
    ├── appliances/
    │   ├── appliances_screen.dart
    │   └── widgets/
    │       ├── appliance_form_sheet.dart
    │       └── consumption_bar_chart.dart
    ├── meters/
    │   ├── meters_screen.dart
    │   └── widgets/
    │       ├── meter_reading_sheet.dart
    │       └── usage_trend_chart.dart
    ├── forecast/
    │   ├── forecast_screen.dart
    │   └── widgets/
    │       ├── forecast_chart.dart
    │       └── tip_card.dart
    └── settings/
        ├── settings_screen.dart
        └── widgets/
            └── slab_editor_sheet.dart
```

### Planned Tests (`Source-Code/test/`)

- `bill_calculator_test.dart` — slab boundaries, open-ended top tier, fixed charge, tax, headroom.
- `forecast_engine_test.dart` — pace calculation, meter/appliance blend, slab-jump risk classification.
- `tips_engine_test.dart` — ranking by kWh savings, slab-avoidance recommendation accuracy.
- `app_controller_test.dart` — CRUD + persistence round-trip using `InMemoryStorage`.
- `widget_test.dart` — app launch, bottom navigation switching, add appliance/meter smoke tests.

---

## 5. Milestones (M1 – M6)

Each milestone is a small, compiling, tested, commit-ready increment that produces one Chrome screenshot in `assets/screenshots/`.

| Milestone | Deliverable | Screenshot | Verification |
|---|---|---|---|
| **M1** | Material 3 light/dark theme, 5-tab `NavigationBar` shell, core models, `BillCalculator` slab engine | `assets/screenshots/01-shell-dashboard.png` | `flutter analyze` (0 errors), `flutter test` (`bill_calculator_test.dart`, shell smoke test) |
| **M2** | `LocalStorage` + `SharedPreferencesStorage`, seeded household data, `AppController`, live Dashboard with bill estimate, slab gauge & top 3 appliances | `assets/screenshots/02-dashboard-data.png` | `flutter analyze` (0 errors), `flutter test` (`app_controller_test.dart`, dashboard widget test) |
| **M3** | Appliances screen: consumption bar chart (`CustomPainter`), category filter/sort, add/edit/delete sheet, enable/disable toggle | `assets/screenshots/03-appliances.png` | `flutter analyze` (0 errors), `flutter test` (appliance CRUD & ranking tests) |
| **M4** | Meters screen: reading log history, delta kWh & daily burn rate, validation (lower reading guard + meter reset), usage trend chart, Dashboard quick-log | `assets/screenshots/04-meters.png` | `flutter analyze` (0 errors), `flutter test` (delta calculation & meter form tests) |
| **M5** | Forecast & Tips screen: `ForecastEngine`, `TipsEngine`, projection vs slab threshold chart, slab-jump alert banner, interactive "what-if" appliance reduction toggles | `assets/screenshots/05-forecast-tips.png` | `flutter analyze` (0 errors), `flutter test` (`forecast_engine_test.dart`, `tips_engine_test.dart`, forecast UI test) |
| **M6** | Tariff & Settings screen: editable slabs (`SlabEditorSheet`), fixed charge, tax %, currency, billing cycle day, theme switcher (System/Light/Dark), reset demo data, polish & empty states | `assets/screenshots/06-settings-tariff.png` | `flutter analyze` (0 errors), `flutter test` (full suite) |

---

## 6. Commit & Screenshot Cadence

Following the standing rules (2 commits per checkpoint via `commit-progression-changelog-builder`):
- Step 1 (audit), Step 2 (`IMPLEMENTATION_PLAN.md`), Step 3 (skeleton + first push), M1–M6 (6 milestones), Step 5 (final release state) = **10 checkpoints / ~20 commits**.
- Screenshots `01` through `06` captured from Chrome running `flutter run -d chrome --web-port=8080` and referenced in each milestone's `CHANGELOG.md` entry. If capture fails, record `screenshot not captured`.

---

## 7. Risks & Open Questions

1. **Missing SDKs (from Step 1 audit):**
   - `flutter` is **not installed** / not on `PATH` on this machine — required before Step 3 (`flutter create`), Step 4 (`analyze`, `test`, Chrome run), and Step 5 (`build apk`, `build appbundle`).
   - `adb` (Android SDK platform-tools) is **not installed** / not on `PATH` — required for Android device testing and verifying the APK toolchain.
   - `python` resolves to the Microsoft Store alias; use `py` (Python 3.13.1) when invoking `update_changelog.py`.
   - `opencode.ps1` is blocked by PowerShell execution policy; `opencode.cmd` (`v2.6.6`) works.
2. **Dual `.git` directory:**
   - Both `mobile app/` (parent workspace, no remote) and `mobile app/test-application/` (remote `Common-Template.git`) contain `.git`. All git commits and pushes should run inside `test-application/` unless instructed otherwise.
3. **`Template:` placeholder:**
   - Your prompt still shows `Template: <TEMPLATE REPO URL, or the folder path on this machine>`. Please confirm whether `https://github.com/SOCS-Elite-WR-2027/Common-Template.git` (`test-application/`) is the intended remote origin for this project, or provide a new repo URL.
4. **Default local tariff slabs & currency:**
   - Defaulting to a 4-tier sample domestic slab schedule in `₹` (INR):
     - Slab 1: 0–100 kWh @ 3.50/kWh
     - Slab 2: 101–200 kWh @ 5.00/kWh
     - Slab 3: 201–400 kWh @ 7.00/kWh
     - Slab 4: 401+ kWh @ 9.00/kWh
     - Fixed charge: 50.00, Tax: 5%
   - All values are editable in Settings. Let me know if you prefer a specific utility/region slab table or currency (e.g., `$`, `€`, `£`).
5. **Release artifacts (Step 5):**
   - Building `.apk` / `.aab` requires Flutter + Android SDK / Java JDK configured. Also confirm whether the `.apk`/`.aab` files should stay untracked (recommended per `PROMPT.md`).
