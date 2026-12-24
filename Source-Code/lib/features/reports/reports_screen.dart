import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: null,
      body: EmptyState(
        icon: Icons.description_outlined,
        title: 'Reports',
        message: 'PDF and CSV report exports will be implemented in a later step.',
      ),
    );
  }
}
