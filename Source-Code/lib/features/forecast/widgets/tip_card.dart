import 'package:flutter/material.dart';

/// Actionable energy-saving tip card with estimated kWh and cost savings.
class TipCard extends StatelessWidget {
  const TipCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Saving Tip')));
  }
}
