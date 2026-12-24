import 'package:flutter/material.dart';

import '../../core/widgets/empty_state.dart';

class BillCalculatorScreen extends StatelessWidget {
  const BillCalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: null,
      body: EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Bill Calculator',
        message: 'Bill calculation will be implemented in a later step.',
      ),
    );
  }
}
