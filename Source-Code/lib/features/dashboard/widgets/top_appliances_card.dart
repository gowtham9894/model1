import 'package:flutter/material.dart';

/// Lists the top consuming household appliances on the Dashboard.
class TopAppliancesCard extends StatelessWidget {
  const TopAppliancesCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Top Appliances')));
  }
}
