import 'package:flutter/material.dart';

import '../appliances/appliances_screen.dart';
import '../billing/bill_calculator_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../energy_saving/energy_saving_screen.dart';
import '../forecast/forecast_screen.dart';
import '../meters/meters_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';

/// Top-level responsive navigation shell for PowerPlan.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _selectedIndex = widget.initialIndex;

  static const _navigationDestinations = <NavigationDestination>[
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Dashboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.bolt_outlined),
      selectedIcon: Icon(Icons.bolt),
      label: 'Appliances',
    ),
    NavigationDestination(
      icon: Icon(Icons.speed_outlined),
      selectedIcon: Icon(Icons.speed),
      label: 'Meter Reading',
    ),
    NavigationDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: 'Bill Calculator',
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights),
      label: 'Forecast',
    ),
    NavigationDestination(
      icon: Icon(Icons.eco_outlined),
      selectedIcon: Icon(Icons.eco),
      label: 'Energy Saving',
    ),
    NavigationDestination(
      icon: Icon(Icons.description_outlined),
      selectedIcon: Icon(Icons.description),
      label: 'Reports',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final screens = <Widget>[
      DashboardScreen(onNavigate: _navigateTo),
      const AppliancesScreen(),
      const MetersScreen(),
      const BillCalculatorScreen(),
      const ForecastScreen(),
      const EnergySavingScreen(),
      const ReportsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _selectedIndex = index),
                  labelType: NavigationRailLabelType.all,
                  destinations: _navigationDestinations
                      .map(
                        (destination) => NavigationRailDestination(
                          icon: destination.icon,
                          selectedIcon: destination.selectedIcon,
                          label: Text(destination.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: KeyedSubtree(
                        key: ValueKey(_selectedIndex),
                        child: screens[_selectedIndex],
                      ),
                    ),
                  ),
                ),
              ],
            )
          : KeyedSubtree(
              key: ValueKey(_selectedIndex),
              child: screens[_selectedIndex],
            ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) =>
                  setState(() => _selectedIndex = index),
              destinations: _navigationDestinations,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
              height: 68,
            ),
    );
  }

  void _navigateTo(int index) {
    if (index >= 0 && index < 8) {
      setState(() => _selectedIndex = index);
    }
  }
}
