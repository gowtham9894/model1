import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';

class EnergySavingScreen extends StatelessWidget {
  const EnergySavingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: null,
      body: EmptyState(
        icon: Icons.eco_outlined,
        title: 'Energy Saving',
        message: 'Personalized energy-saving recommendations will be added in a later step.',
      ),
    );
  }
}
