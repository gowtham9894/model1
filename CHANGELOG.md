# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [aee445f] - 2026-12-26 15:28:02 IST

- **Progression**: `0e0d7c6` --> `f973bd8` --> `aee445f`
- **Old Commit Hash**: `0e0d7c6`
- **New Commit Hash**: `aee445f`
- **Timestamp (IST)**: `2026-12-26 15:28:02 IST`
- **Commit Message**: `feat(settings): implement PowerPlan settings and notifications(STEP 11)`

### Progression Summary
Added editable household details and per-household tariff configurations, including slab creation, editing, and deletion.
Added notification preferences with persistence, permission feedback, and scheduling controls.
Integrated the settings experience and added focused serialization, validation, and notification tests.

### Keylogger Report
The newest log, `2026-12-24__14-09-50.log`, contains app-building prompts and frequent clipboard, editor, and browser shortcuts.
It also records GitHub push activity, but does not explicitly mention household settings, tariffs, or notifications.
No keylogger data, credentials, or `android/local.properties` were staged.

---

## [0e0d7c6] - 2026-12-26 14:49:31 IST

- **Progression**: `1755e3f` --> `0e0d7c6`
- **Old Commit Hash**: `1755e3f`
- **New Commit Hash**: `0e0d7c6`
- **Timestamp (IST)**: `2026-12-26 14:49:31 IST`
- **Commit Message**: `feat(reports): implement electricity reports and analytics(STEP 10)`

### Progression Summary
Added period-based consumption, bill, and appliance analytics with key summary metrics.
Introduced monthly consumption and bill comparisons with forecast values.
Added CSV/PDF exports, dashboard bill metrics, report tests, and a screenshot.

### Keylogger Report
The newest dated log, `2026-12-24__14-09-50.log`, records app-building prompts and frequent editor/browser clipboard shortcuts.
It also records GitHub push activity, but does not mention the reports analytics or export implementation in this commit.
No keylogger logs or local-properties were included in the staged files.

---

## [7548171] - 2026-12-24 16:10:00 IST

- **Progression**: `af1a843` --> `cc00d70` --> `7548171`
- **Old Commit Hash**: `af1a843` (changelog commit: `cc00d70`)
- **New Commit Hash**: `7548171`
- **Timestamp (IST)**: `2026-12-24 16:10:00 IST`
- **Commit Message**: `feat(billing): implement electricity bill calculatorstep-7`

### Progression Summary
Implemented meter and manual-units bill calculation with selectable tariff configurations.
Added detailed progressive and flat tariff breakdowns, fixed charges, additional charges, tax, and bill history.
Added duplicate prevention, database metadata migration, dashboard estimate labels, and detailed billing tests.

### Keylogger Report
The latest 2026-12-24__16-03-35.log records continued billing prompt review and commit requests.
It aligns with calculator implementation, testing, and screenshot preparation.
No keylogger binary or log files were included in the primary commit.

---

## [af1a843] - 2026-12-24 15:45:00 IST

- **Progression**: `bccd32c` --> `3dc9845` --> `af1a843`
- **Old Commit Hash**: `bccd32c` (changelog commit: `3dc9845`)
- **New Commit Hash**: `af1a843`
- **Timestamp (IST)**: `2026-12-24 15:45:00 IST`
- **Commit Message**: `feat(meter): implement electricity meter reading management(step6)`

### Progression Summary
Implemented meter reading CRUD, date filtering, history details, rollover handling, and historical sequence recalculation.
Added reusable unit calculations and a responsive usage trend chart with loading, empty, and error states.
Added validation and unit tests for readings, future dates, billing periods, filters, and rollover calculations.

### Keylogger Report
The latest 2026-12-24__15-03-51.log records continued prompt review and the approved commit request.
It aligns with meter implementation, validation, testing, and screenshot verification.
No keylogger binary or log files were included in the primary commit.

---

## [bccd32c] - 2026-12-24 15:40:04 IST

- **Progression**: `1c9ff93` --> `de9d535` --> `bccd32c`
- **Old Commit Hash**: `1c9ff93` (changelog commit: `de9d535`)
- **New Commit Hash**: `bccd32c`
- **Timestamp (IST)**: `2026-12-24 15:40:04 IST`
- **Commit Message**: `feat(appliances): implement household appliance management`

### Progression Summary
Implemented appliance CRUD screens, add/edit forms, filtering, details, and deletion confirmation.
Added shared active-consumption and highest-consumer calculations for appliance and dashboard views.
Added appliance validation and management tests for calculation, filtering, and form behavior.

### Keylogger Report
The latest 2026-12-24__15-03-51.log records continued prompt review and commit requests.
It aligns with appliance implementation, test validation, and the approved commit checkpoint.
No keylogger binary or log files were included in the primary commit.

---

## [1c9ff93] - 2026-12-24 15:31:25 IST

- **Progression**: `c7fb4e6` --> `a408904` --> `1c9ff93`
- **Old Commit Hash**: `c7fb4e6` (changelog commit: `a408904`)
- **New Commit Hash**: `1c9ff93`
- **Timestamp (IST)**: `2026-12-24 15:31:25 IST`
- **Commit Message**: `feat(dashboard): implement PowerPlan electricity dashboard`

### Progression Summary
Implemented a responsive PowerPlan dashboard with loading, empty, error, and refresh states.
Connected meter readings, appliances, bills, tariffs, consumption history, and recommendations to persistent repositories.
Added reusable summary cards, a six-month kWh chart, quick actions, and focused dashboard tests.

### Keylogger Report
The latest 2026-12-24__15-03-51.log records continued prompt review and the commit request.
It aligns with dashboard implementation, test validation, and screenshot setup work.
No keylogger binary or log files were included in the primary commit.

---

## [c7fb4e6] - 2026-12-24 15:15:09 IST

- **Progression**: `d3b51c8` --> `dc7981e` --> `c7fb4e6`
- **Old Commit Hash**: `d3b51c8` (changelog commit: `dc7981e`)
- **New Commit Hash**: `c7fb4e6`
- **Timestamp (IST)**: `2026-12-24 15:15:09 IST`
- **Commit Message**: `feat(data): implement PowerPlan local database and repositories`

### Progression Summary
Implemented persistent SQLite storage for native and web PowerPlan builds.
Added complete data models and CRUD repositories for appliances, meters, tariffs, bills, consumption, settings, and recommendations.
Added database initialization, first-run sample data, validation, and persistence tests.

### Keylogger Report
The latest 2026-12-24__15-03-51.log records continued prompt review and the commit request.
It aligns with database implementation work and staging only the Source-Code data layer.
No keylogger binary or log files were included in the primary commit.

---

## [ea583cd] - 2026-12-24 14:36:17 IST

- **Progression**: `b892825` --> `ad490df` --> `ea583cd`
- **Old Commit Hash**: `b892825` (changelog commit: `ad490df`)
- **New Commit Hash**: `ea583cd`
- **Timestamp (IST)**: `2026-12-24 14:36:17 IST`
- **Commit Message**: `feature1`

### Progression Summary
Established the PowerPlan application foundation without replacing the existing Flutter app.
Added responsive navigation, theme tokens, reusable widgets, repository storage, and app controller state.
Added foundation coverage and resolved the baseline `Icons.water_heater` analyzer compatibility issue.

### Keylogger Report
The latest 2026-12-24__14-09-50.log records work on the running app and navigation to commit and push prompts.
It includes retry, backspace, and paste actions aligned with the staged Source-Code foundation review.
No keylogger or keylogger-log changes were included in the primary commit.

---

## [fa74974] - 2026-12-24 10:30:10 IST

- **Progression**: `7ed6a7c` --> `fa74974`
- **Old Commit Hash**: `7ed6a7c`
- **New Commit Hash**: `fa74974`
- **Timestamp (IST)**: `2026-12-24 10:30:10 IST`
- **Commit Message**: `first commit`

### Progression Summary
Added the root template baseline with Flutter Source-Code, apk and assets placeholders, and OpenCode wiring.
Included the Home Management app scaffold, bill calculator, Android/web platform files, and tests.
Added the commit progression skill, AGENTS.md instructions, and Windows keylogger scripts.
Re-based onto model1's initial commit, kept its README, and left the nested test-application/ repository out.

### Keylogger Report
Checked newest keylog file 2026-12-24__10-13-17.log (297 bytes) against commit fa74974.
It records copy and paste actions between PROMPT.md and the opencode chat in Visual Studio Code.
These actions align with staging the template files and approving the initial baseline commit.
No unexpected edits or commands appear in the newest log window.

---

## [a227479] - 2026-12-23 22:11:23 IST

- **Progression**: `c350c21` --> `a54d299` --> `a227479`
- **Old Commit Hash**: `c350c21` (changelog commit: `a54d299`)
- **New Commit Hash**: `a227479`
- **Timestamp (IST)**: `2026-12-23 22:11:23 IST`
- **Commit Message**: `feat(calc): add android/web platforms and fix BillCalculator slab tests`

### Progression Summary
Ran flutter create for android and web platforms in Source-Code/ and generated pubspec.lock and analysis_options.yaml.
Fixed BillCalculator.calculate() clamp error when totalKwh is below slab.minKwh using an early break and upper-limit cap.
Updated bill_calculator_test.dart expected charge for 450 kWh from 1850 to 2700; all 8 tests pass.
Screenshot: not captured (Chrome launched on port 8080; capture pending).

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-23__22-08-46.log (20 bytes) is the newest log file.
Records the user typing what_happened and yes to approve this commit checkpoint.
No other edits were recorded during this short approval window.
Entries match approving commit a227479 via the changelog workflow.

---

## [c350c21] - 2026-12-23 11:39:30 IST

- **Progression**: `ddb4d75` --> `e4c50d0` --> `c350c21`
- **Old Commit Hash**: `ddb4d75` (changelog commit: `e4c50d0`)
- **New Commit Hash**: `c350c21`
- **Timestamp (IST)**: `2026-12-23 11:39:30 IST`
- **Commit Message**: `chore(scaffold): add Home Management lib/ skeleton and pubspec.yaml`

### Progression Summary
Created Source-Code/pubspec.yaml and test/widget_test.dart for Home Management (home_management).
Scaffolded all 33 Dart files in Source-Code/lib/ matching IMPLEMENTATION_PLAN.md (core, data, state, features).
flutter create, flutter analyze, and flutter test remain pending because Flutter SDK is not installed on PATH.
Screenshot: not captured (Step 3 scaffold only; Flutter SDK missing).

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-23__11-00-32.log (64 bytes) is the newest log file in this session.
Records Chrome navigation and VS Code opencode chat entries: git push -u origin main, confirm, and yes.
Earlier log 2026-12-23__10-00-05.log (1313 bytes) covers the morning GitHub push retry.
Recorded actions align with approving Step 3 and committing the scaffold.

---

## [ddb4d75] - 2026-12-22 20:01:44 IST

- **Progression**: `0bc95d4` --> `ddb4d75`
- **Old Commit Hash**: `0bc95d4`
- **New Commit Hash**: `ddb4d75`
- **Timestamp (IST)**: `2026-12-22 20:01:44 IST`
- **Commit Message**: `docs(plan): add implementation plan for Home Management`

### Progression Summary
Added IMPLEMENTATION_PLAN.md defining the offline-first Home Management Flutter electricity analyser.
Specified 5 Material 3 bottom-nav screens, local tariff slab calculation, shared_preferences persistence, and lib/ layout.
Scoped milestones M1-M6 with analyze/test checks and planned Chrome screenshot paths (01-06).
Screenshot: not captured (planning-only checkpoint; no app code written yet).

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-22__19-50-59.log (844 bytes) captures this session in VS Code, Chrome, and WhatsApp Web.
Records git remote commands (git remote add origin, git remote -v), viewing a GitHub repo (sample1app), and pasting into PROMPT.md.
Ends with typing /commit in VS Code (with two backspaces), aligning with this commit checkpoint.
A newer log file, 2026-12-22__20-00-34.log, is currently empty (0 bytes).

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
