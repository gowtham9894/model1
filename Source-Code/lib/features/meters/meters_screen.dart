import 'package:flutter/material.dart';

/// Meter reading log history and daily burn-rate summary.
class MetersScreen extends StatelessWidget {
  const MetersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meter Readings')),
      body: const Center(child: Text('Meters')),
    );
  }
}
