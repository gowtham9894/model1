import 'package:flutter/material.dart';

/// Month-end bill forecast, slab-jump warning, and actionable saving tips.
class ForecastScreen extends StatelessWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forecast & Tips')),
      body: const Center(child: Text('Forecast')),
    );
  }
}
