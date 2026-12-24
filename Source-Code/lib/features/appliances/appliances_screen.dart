import 'package:flutter/material.dart';

/// Appliance inventory, consumption ranking, and add/edit actions.
class AppliancesScreen extends StatelessWidget {
  const AppliancesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appliances')),
      body: const Center(child: Text('Appliances')),
    );
  }
}
