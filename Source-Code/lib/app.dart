import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/navigation/main_shell.dart';

/// Exposes the current [ThemeMode] to the widget tree so any screen can toggle it.
class ThemeModeScope extends InheritedNotifier<ValueNotifier<ThemeMode>> {
  const ThemeModeScope({
    super.key,
    required ValueNotifier<ThemeMode> notifier,
    required super.child,
  }) : super(notifier: notifier);

  static ValueNotifier<ThemeMode> of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<ThemeModeScope>();
    assert(scope != null, 'No ThemeModeScope found in context');
    return scope!.notifier!;
  }

  @override
  bool updateShouldNotify(ThemeModeScope oldWidget) => false;
}

/// Root application widget for Home Management.
class HomeManagementApp extends StatefulWidget {
  const HomeManagementApp({super.key});

  @override
  State<HomeManagementApp> createState() => _HomeManagementAppState();
}

class _HomeManagementAppState extends State<HomeManagementApp> {
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier(ThemeMode.system);

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeModeScope(
      notifier: _themeMode,
      child: ListenableBuilder(
        listenable: _themeMode,
        builder: (context, _) => MaterialApp(
          title: 'Home Management',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _themeMode.value,
          home: const MainShell(),
        ),
      ),
    );
  }
}
