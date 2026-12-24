import 'package:flutter/material.dart';

/// Trend chart of kWh consumption across logged meter readings.
class UsageTrendChart extends StatelessWidget {
  const UsageTrendChart({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: 160, child: Center(child: Text('Usage Trend Chart')));
  }
}
