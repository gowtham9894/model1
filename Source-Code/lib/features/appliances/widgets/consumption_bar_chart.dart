import 'package:flutter/material.dart';

/// Horizontal bar chart showing monthly kWh share by appliance.
class ConsumptionBarChart extends StatelessWidget {
  const ConsumptionBarChart({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 160, child: Center(child: Text('Consumption Chart')));
  }
}
