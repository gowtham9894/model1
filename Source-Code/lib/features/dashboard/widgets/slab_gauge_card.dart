import 'package:flutter/material.dart';

/// Displays active tariff slab progress and headroom to the next slab.
class SlabGaugeCard extends StatelessWidget {
  const SlabGaugeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Slab Gauge')));
  }
}
