import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/navigation/main_shell.dart';
import 'state/app_controller.dart';

/// Exposes the current [ThemeMode] to the widget tree so any screen can toggle it.
class ThemeModeScope extends InheritedNotifier<ValueNotifier<ThemeMode>> {
  const ThemeModeScope({
    super.key,
    required ValueNotifier<ThemeMode> notifier,
    required super.child,
  }) : super(notifier: notifier);

  static ValueNotifier<ThemeMode> of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'No ThemeModeScope found in context');
    return scope!.notifier!;
  }

  @override
  bool updateShouldNotify(ThemeModeScope oldWidget) => false;
}

class AppControllerScope extends InheritedNotifier<AppController> {
  const AppControllerScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppControllerScope>();
    assert(scope != null, 'No AppControllerScope found in context');
    return scope!.notifier!;
  }

  @override
  bool updateShouldNotify(AppControllerScope oldWidget) => false;
}

/// Root application widget for PowerPlan.
class HomeManagementApp extends StatefulWidget {
  const HomeManagementApp({super.key});

  @override
  State<HomeManagementApp> createState() => _HomeManagementAppState();
}

class _HomeManagementAppState extends State<HomeManagementApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.system);
  final AppController _appController = AppController();
  bool _themeSynced = false;

  @override
  void initState() {
    super.initState();
    _appController.addListener(_syncTheme);
    _appController.load();
  }

  void _syncTheme() {
    final settings = _appController.state?.settings;
    if (settings != null && !_themeSynced) {
      _themeSynced = true;
      _themeMode.value = settings.themeMode;
    }
  }

  @override
  void dispose() {
    _appController.removeListener(_syncTheme);
    _appController.dispose();
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppControllerScope(
      controller: _appController,
      child: ThemeModeScope(
        notifier: _themeMode,
        child: ListenableBuilder(
          listenable: _themeMode,
          builder: (context, _) => MaterialApp(
            title: 'PowerPlan',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _themeMode.value,
            home: const MainShell(),
          ),
        ),
      ),
    );
  }
}
